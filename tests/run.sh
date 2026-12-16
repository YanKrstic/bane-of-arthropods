#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
engine=${GODOT:-godot}
for test in sweep regions stance impact gait terrain damage climb controls routes swarm; do
    log=$("$engine" --headless --fixed-fps 60 --quit-after 4600 --script "tests/$test.gd" 2>&1)
    printf '%s\n' "$log"
    if [[ "$log" == *"ERROR:"* || "$log" != *"PASS $test"* ]]; then
        exit 1
    fi
done
