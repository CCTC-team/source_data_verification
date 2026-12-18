# HTTP end-to-end tests (developer use)

These Python scripts check what the Cypress features in `automated_tests/` can't, or don't yet: parallel sessions, requests
the page never offers but the server must refuse, changes made through the API, and what is saved in the database. They
drive the module through REDCap's web interface and API as real users, against the local `CCTC_REDCap_Docker` container.
They do **not** reset the database: each `setup_project.py` run creates a new project. They don't run in CI.

Requirements: Python 3.10+ (standard library only), the container running on https://localhost:8443, and the CCTC test
users Test_Admin and Test_User1 to Test_User4 (password `Testing123`). The scripts use whichever REDCap version is
running. The project-type fixtures are the Cypress ones in `automated_tests/fixtures`. Run everything from this directory.

| Script | Purpose |
|---|---|
| `rc.py` | Minimal REDCap client: login, data entry pages, module pages, module AJAX (JSMO protocol), API, SQL via `docker exec` |
| `setup_project.py <fixture> <title> [trigger]` | Enables the module, creates a project from `ProjectTypes/<fixture>.xml`, imports data, assigns roles and a DAG, configures the module. Writes `pid_<fixture>.txt` |
| `test_access.py <pid>` | Dashboard tabs and CSV exports hide forms the user cannot view; the CSV formula guard covers tab; actions the page never offers are refused and save nothing (25 checks) |
| `test_integrity.py <pid>` | Read-only form rights cannot respond; sync is monitor-only; changes made through the API are found by the sync and on form open; plan changes on complete forms; SDV state of deleted or re-created records is cleared (27 checks) |
| `test_concurrency.py <pid> <record> <event_id> [instrument] [instance] [rounds]` | Parallel monitor sessions on one pending form instance: concurrent query raises create one query; a form is never completed while a query raised in parallel is open (37 checks with the default 5 rounds) |
| `perf_seed.py <pid> <n>` + `perf_seed_activity.sql` | Seeds a large project and equivalent SDV/DRW activity. Raises REDCap's record limit for Development projects on that project only |
| `bench.py` | Times the module against Monitoring QR's `GetMonitorQueries` (installed temporarily, then dropped) on the project in `pid_perf.txt`. Needs a `monitoring_qr_v*` module folder next to this module |

Typical run:

```sh
python3 setup_project.py RepeatingEvents_DoubleArm_withDAGs "SDV test"
python3 test_access.py $(cat pid_RepeatingEvents_DoubleArm_withDAGs.txt)
python3 test_integrity.py $(cat pid_RepeatingEvents_DoubleArm_withDAGs.txt)
```

Benchmark (about 5 minutes; use the second run's figures, and run nothing else meanwhile):

```sh
python3 setup_project.py RepeatingEvents_DoubleArm_withDAGs "SDV perf"
cp pid_RepeatingEvents_DoubleArm_withDAGs.txt pid_perf.txt
PID=$(cat pid_perf.txt)
python3 perf_seed.py $PID 5000
DT=$(docker exec CCTC_REDCap_Docker mysql -uroot -proot redcap -N -e "select data_table from redcap_projects where project_id=$PID")
(echo "SET @PID=$PID; SET @DT='$DT';"; cat perf_seed_activity.sql) | docker exec -i CCTC_REDCap_Docker mysql -uroot -proot redcap
python3 bench.py; python3 bench.py
```

The scripts briefly set an API token for `test_admin` (and clear it again) and use the database root password from
the local Docker set-up. They are for the local development container only.
