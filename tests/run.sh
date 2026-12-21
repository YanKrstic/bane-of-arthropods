#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
engine=${GODOT:-godot}
for test in arm debris sweep momentum brake regions waist stance impact finish pounce danger behavior profiles variation gait terrain damage climb controls routes swarm spawn_chain chain_motion chain_split chain_blade chain_attack chain_bite chain_load chain_response settling blood stains traces bite occupancy fire heat fire_contact panic fire_load rig maps cave cave_spawn hollow player_marks melee display; do
    log=$("$engine" --headless --fixed-fps 60 --quit-after 4600 --script "tests/$test.gd" 2>&1)
    printf '%s\n' "$log"
    if [[ "$log" == *"ERROR:"* || "$log" != *"PASS $test"* ]]; then
        exit 1
    fi
done
