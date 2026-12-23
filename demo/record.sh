#!/usr/bin/env bash
#
# record.sh - record the SDV demo walkthrough as an MP4, then cut the admin setup off the start.
#
# WARNING: like any Cypress feature, this resets the shared REDCap database in CCTC_REDCap_Docker.
#
# Usage (from anywhere):   demo/record.sh [output.mp4]
# Default output:          demo/SDV demo - monitor walkthrough.mp4 (gitignored)
# Pace:                    CYPRESS_DEMO_PACE_MS=1200 CYPRESS_DEMO_CAPTION_MS=3500 demo/record.sh
#
# Needs ffmpeg (brew install ffmpeg) for the trim. Without it the untrimmed Cypress video is kept.
set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(basename "$(dirname "$DEMO_DIR")")"
CYPRESS_DIR="$(cd "$DEMO_DIR/../../../../redcap_cypress" && pwd)"
REL="../redcap_source/modules/$MODULE_DIR/demo"
FEATURE="SDV monitor walkthrough.feature"
OUT="${1:-$DEMO_DIR/SDV demo - monitor walkthrough.mp4}"

cd "$CYPRESS_DIR"
rm -f "cypress/results/json/SDV monitor walkthrough"*.json

# The spec pattern is overridden so Cypress accepts a feature outside automated_tests/. That also stops
# step definitions being found from the feature's folder, so both folders are listed here.
CYPRESS_stepDefinitions="{cypress/support/step_definitions/**,$REL/step_definitions/**}" \
CYPRESS_SPEC_PATTERN="$REL/*.feature" \
CYPRESS_VIDEO=true \
CYPRESS_VIEWPORT_WIDTH=1280 \
CYPRESS_VIEWPORT_HEIGHT=720 \
CYPRESS_NO_COMMAND_LOG=1 \
  npm run test:local -- --spec "$REL/$FEATURE"

VIDEO="cypress/videos/$FEATURE.mp4"
REPORT="$(ls -t "cypress/results/json/SDV monitor walkthrough"*.json | head -1)"

if ! command -v ffmpeg >/dev/null; then
  cp "$VIDEO" "$OUT"
  echo "ffmpeg not found: saved the untrimmed video to $OUT"
  exit 0
fi

# The setup scenarios run first; their total duration is where the first demo scene starts.
START="$(python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
ms = sum(t["duration"] for s in d["results"][0]["suites"] for t in s["tests"] if t["title"].startswith("Setup"))
print(ms / 1000 + 1)
' "$REPORT")"

ffmpeg -loglevel error -y -ss "$START" -i "$VIDEO" -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -movflags +faststart -an "$OUT"
echo "Saved: $OUT (setup trimmed: first ${START}s)"
