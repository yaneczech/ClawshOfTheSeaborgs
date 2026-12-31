#!/bin/bash
# A match of several running games with each other: net_play.sh <card> <friends> [turns after which the last friend quits] [folder for pictures]
cd "$(dirname "$0")/../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
export CARD=$1 FRIENDS=$2 DIR=$4 SEABORGS_PORT=$((25000 + 10 * $1 + $2))
T="$G --path . -s res://game/tests/net_play.gd"
filter() { grep --line-buffered -E "FAIL|ERROR|SUM|TOLD|PASS|QUITS|DRIFT|at: .*res:"; }
ROLE=host $T 2>&1 | filter &
for i in $(seq 1 $2); do
	if [ "$i" = "$2" ] && [ "${3:-0}" != 0 ]; then QUITS=$3 ROLE=guest $T 2>&1 | filter & else ROLE=guest $T 2>&1 | filter & fi
done
wait
