#!/bin/bash
# Two running games, dropped lines and a host that goes away in the middle: net_back.sh [folder for pictures]
cd "$(dirname "$0")/../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
export DIR=$1 SEABORGS_PORT=${SEABORGS_PORT:-25900}
T="$G --path . -s res://game/tests/net_back.gd"
filter() { grep --line-buffered -E "ok   |FAIL|ERROR|SUM|PASS|DRIFT|at: .*res:"; }
ROLE=host $T 2>&1 | filter &
ROLE=guest $T 2>&1 | filter &
wait
