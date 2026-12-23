# SDV demo video

`SDV monitor walkthrough.feature` is a narrated walkthrough of the module for monitors. It is not a test. Cypress runs
it slowly, with captions at the bottom of the screen, and records the run as an MP4.

It is kept outside `automated_tests/`, so CI and the normal test runs never pick it up.

## What it shows

| Scene | User | Content |
|---|---|---|
| Setup (2 scenarios) | Admin | Enables the module, creates "SDV Demo Study", assigns roles, imports data. Runs at full speed, so trim it out. |
| 1. The SDV plan | Monitor | Required / optional / excluded fields; makes a field required; plan change history |
| 2. Verify fields | Monitor | SDV panel and badges; SDV complete is blocked; verifies a field |
| 3. Raise a query | Monitor | Raises a query on the email field |
| 4. The site answers | Data entry | Sees the query, corrects the value, sends a response |
| 5. Complete SDV | Monitor | Accepts the response, verifies all required fields, marks SDV complete, shows history |
| 6. Re-verification | Data entry, then monitor | A changed value re-opens SDV; monitor re-verifies |
| 7. SDV Dashboard | Monitor | Filters, Queries tab, Summary tab, Sync now |

## Recording

**Running it resets the shared REDCap database**, the same as any Cypress feature. Needs the `CCTC_REDCap_Docker`
container running and `ffmpeg` (`brew install ffmpeg`).

```sh
demo/record.sh                       # saves demo/SDV demo - monitor walkthrough.mp4 (gitignored)
demo/record.sh ~/Desktop/sdv.mp4     # or choose where it goes
```

- The script runs the walkthrough at 1280x720 with Cypress's command log hidden, then cuts the admin setup off the
  start of the video (it reads the setup scenarios' duration from the run report). The result is about 5 minutes.
- Pace: `CYPRESS_DEMO_PACE_MS` (pause after each step, default 1200) and `CYPRESS_DEMO_CAPTION_MS` (how long each new
  caption is held, default 3500), e.g. `CYPRESS_DEMO_PACE_MS=1800 demo/record.sh`.
- The video has no sound. To add a voice-over, open it in iMovie or QuickTime Player.

## Changing it

- Captions: `I show the demo caption "<text>" titled "<heading>"`, or `I show the demo caption "<text>"` to keep the
  current heading. `I hide the demo caption` removes it.
- Only scenarios tagged `@demo` are slowed down and captioned.
- All the other steps are the module's own test steps from `automated_tests/step_definitions/`. The demo's own steps
  are in `step_definitions/demo.js`.
- Data is made up: the project and records come from the test fixtures.
