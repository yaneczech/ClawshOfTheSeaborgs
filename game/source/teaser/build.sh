#!/bin/bash
# Films the teaser in the game and cuts it: dist/clawsh-teaser.mp4. Mac only, it encodes with AVFoundation.
# PYTHON=<python with numpy and Pillow> game/source/teaser/build.sh [shots to film again]
# FILM=<folder> keeps the shots between runs; they take about 17 GB.
set -euo pipefail
cd "$(dirname "$0")/../../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
F=${FILM:-$(mktemp -d)}
export SEABORGS_TEST=1
ALL="tear plow table reef calm snap boom title vents fall upper boss garden wreck motor"
[ $# -gt 0 ] && ALL="$*"
mkdir -p "$F" dist
# A recording is as big as the window of the project, whatever --resolution says.
[ -e override.cfg ] && { echo "override.cfg is in the way"; exit 1; }
trap 'rm -f override.cfg' EXIT
printf '[display]\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\n' > override.cfg
export G F
film() {
	rm -rf "${F:?}/$1"; mkdir -p "$F/$1"
	SHOT=$1 "$G" --path . --disable-vsync --fixed-fps 60 --write-movie "$F/$1/f.png" -s res://game/source/teaser/shots.gd > "$F/$1/log.txt" 2>&1
	grep -hE 'REFUSED|SCRIPT ERROR' "$F/$1/log.txt" || true
	echo "$1 filmed"
}
export -f film
echo $ALL | tr ' ' '\n' | xargs -P 3 -I{} bash -c 'film {}'
rm -f override.cfg
"$G" --headless --path . -s res://game/source/teaser/logo.gd -- "$F/logo.png" > /dev/null
swiftc -O game/source/teaser/encode.swift -o "$F/encode"
"${PYTHON:-python3}" game/source/teaser/build.py "$F" "$F/logo.png" "$F/encode" dist/clawsh-teaser.mp4
