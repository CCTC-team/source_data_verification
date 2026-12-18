# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Source Data Verification (SDV) is a REDCap External Module (repo `CCTC-team/source_data_verification`, PHP 8.1+,
EM framework 16, namespace `CCTC\SourceDataVerificationModule`). Workspace-wide rules (git, PRs, CI hazards, local
Cypress) are in the CLAUDE.md files higher up the tree. This file covers only this module.

- [README.md](README.md): what the module does, from the user's side. Keep it in step with behaviour changes.
- [CODE_WALKTHROUGH.md](CODE_WALKTHROUGH.md): request-by-request tour of the code. Read it before changing
  `SdvService`. Update it when a flow changes.
- `AIPlans/InProgress/`: the current work plan (gitignored, local only).

## Commands

There is no build step and no linter. The folder is bind-mounted into the `CCTC_REDCap_Docker` container as
`modules/source_data_verification_v1.0.0`, so a saved edit is live straight away.

**Cypress features** (`automated_tests/E.131.*.feature`) reset the shared DB, so ask before running them locally. They
run from `redcap_cypress/`, because `cypress.config.js` already picks up `../redcap_source/modules/*/automated_tests/**/*.feature`:

```sh
cd ../../../redcap_cypress
npm run test:local -- --spec "../redcap_source/modules/source_data_verification_v1.0.0/automated_tests/E.131.1400 - SDV plan for a whole form.feature"
```

If other module versions are present under `modules/`, limit step definitions with `CYPRESS_stepDefinitions=...`.

**HTTP end-to-end tests** (`tests/http/`, Python 3.10+, standard library only) cover what Cypress can't. These don't reset
the DB: each setup run creates a new project. Run them from `tests/http/`.

```sh
python3 setup_project.py RepeatingEvents_DoubleArm_withDAGs "SDV test"   # writes pid_<fixture>.txt
python3 test_access.py $(cat pid_RepeatingEvents_DoubleArm_withDAGs.txt)    # also test_integrity / test_concurrency
```

See [tests/http/README.md](tests/http/README.md) for each script.

**Security scan**: use the `bin/scan` command in the workspace CLAUDE.md, with `<dir>` = `source_data_verification_v1.0.0`.

## Architecture

The layers run **hooks / pages → `SdvService` → `SdvPlan` + `Repository` → DB**. Each layer calls only the ones below it.

- `SourceDataVerificationModule::services($pid)` builds a fresh `[Settings, Repository, SdvPlan, SdvService, Project]`
  on every call. `SdvPlan` caches each instrument's plan for the rest of the request, so call `services()` again after a
  plan change to get a service that sees the new plan.
- **All SDV state lives in the `sdv_*` tables** ([sql/schema.sql](sql/schema.sql), created with `IF NOT EXISTS` on
  system enable and never dropped). The module uses no status field on the form and no Data Resolution Workflow, and it
  modifies no core files. A schema change must be an idempotent statement that also works on existing installs.
- **Hashes, not copies**: `sdv_field` and `sdv_form.snapshot` store `ValueHasher` SHA-256 hashes. The hasher sorts
  checkbox values first. Never store participant values in module tables.
- **SQL**: all of it goes in `Repository`. Every statement is parameterised and scoped by project, and goes to the
  primary database, never a read replica.
- **Every state-changing action** follows the template `locked($ctx, fn)` → `repo->transaction()` → `load($ctx, forUpdate: true)`.
  The form row is locked before anything is read, then the checks run, then the write, which includes an `sdv_audit`
  row. After the commit comes `logEvent('SDV: …')` to project Logging. `transaction()` retries the whole closure on a
  deadlock, so the closure may only touch the database: no logging, no output, no other side effects.
- **Plan**: each field's default requirement comes from its action tags (ignore tag → `excluded`, flag regex →
  `required`, anything else → `optional`). `sdv_plan` rows override that. The record ID, descriptive fields and
  `<form>_complete` never take part. Plan changes go through `SdvService::applyPlan()`, which in the same transaction
  sends every `complete` form missing a newly required verification to `reverify`. It runs under a named lock per project
  and instrument. Setting a whole form to required or optional skips fields with the ignore tag. When a change takes an
  instrument into or out of "every field excluded", open forms may be set to `not_required` (setting
  `all-excluded-form-status`) or restored; see CODE_WALKTHROUGH section 4.
- **Change detection** (`detectChanges` + `triggerFires`) runs in three places: when the form is opened
  (`redcap_data_entry_form`), when it is saved (`redcap_save_record` → `onSave`), and during the dashboard `sync()`,
  which is how imports and API writes get caught. Fields that are currently `excluded` are left out of the comparison with
  the completion snapshot. The save hook catches everything and must never block a user's save.
  Deletions are found from the project log, because REDCap has no delete hook.
- **AJAX**: `js/sdv-form.js` calls `jsModule.ajax(action, payload)`, which goes to `redcap_module_ajax`. That method
  checks the user's role, `MONITOR_ACTIONS` and `assertAccess` (form rights plus DAG), runs the matching `SdvService`
  method, and returns `{ok, state}` through `utf8Safe()`. The JS then re-renders from `state`. To add an action, list
  it in `config.json` `auth-ajax-actions` (and in `MONITOR_ACTIONS`/`QUERY_ACTIONS` where it belongs), and add a case
  to the switch.
- **Permissions** are all in `Roles` (`canViewForm`, `canEditForm`, `canRespond`, `canEditPlan`, `canSync`). A role
  can hold only one of monitor, data entry or data manager. `validateSettings` enforces this.
- **Pages** (`dashboard.php`, `plan.php`, `export.php`) start with `page_init.php`. DAG and form-rights filters are
  applied in SQL (`Dashboard::viewableInstruments()`) so that paging and exports stay correct. CSV export prefixes
  cells that start with `= + - @`, a tab or a carriage return.
- **Settings**: a new setting goes in `config.json`, gets a typed getter in `classes/Settings.php`, gets validated in
  `validateSettings` if needed, and gets a row in the README settings table. Configuration changes are written to the
  module's View Logs page by `auditConfigurationChange`.

## Tests and CI

- Feature IDs are `E.131.<n>` (steps of 100). Each feature's first line is its URS line, which must match
  `automated_tests/urs/User Requirement Specification.spec`. Retired features are renamed `… - REDUNDANT.feature`.
- Project-type fixtures (`E.131.1600`–`3000`) use `automated_tests/fixtures/{cdisc_files/ProjectTypes,import_files}`.
- Step definitions for this module go in `automated_tests/step_definitions/external_module.js`, with the doc-block
  format already used there. The `BeforeStep`/`AfterStep` hooks at the top of that file make rctf's save step wait for
  the page to reload. Keep them.
- CI ([.github/workflows/cypress-tests.yml](.github/workflows/cypress-tests.yml)) runs on push to `main` or on
  dispatch, not on PRs. It shards the features round-robin over 4 shards (`SHARD_TOTAL` must equal the matrix length)
  and publishes the report under `EM_VERSION`. Bump the version (`em-patch-bump` skill) before testing changes to a
  released version.
