#!/bin/bash
# Two running games that talk to each other and let the time run out: net_talk.sh [folder for pictures]
cd "$(dirname "$0")/../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
export DIR=$1 SEABORGS_PORT=${SEABORGS_PORT:-25950}
T="$G --path . -s res://game/tests/net_talk.gd"
filter() { grep --line-buffered -E "ok   |FAIL|ERROR|PASS|DRIFT|at: .*res:"; }
ROLE=host $T 2>&1 | filter &
ROLE=guest $T 2>&1 | filter &
wait
