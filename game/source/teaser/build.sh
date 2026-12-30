#!/bin/bash
# Films the teaser in the game and cuts it: dist/clawsh-teaser.mp4 and its English twin. Mac only, it encodes with AVFoundation.
# PYTHON=<python with numpy and Pillow> game/source/teaser/build.sh [shots to film again]
# TALL=1 makes the upright one for a phone, 1080x1920: dist/clawsh-teaser-reels.mp4 and its English twin. It needs a FILM of its own.
# SHORT=1 cuts only what is new in this version, from the same shots, wide or TALL: dist/clawsh-novinky.mp4 and so on.
# FILM=<folder> keeps the shots between runs; they take about 40 GB. ONLY=film or ONLY=cut does half of the work.
set -euo pipefail
cd "$(dirname "$0")/../../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
F=${FILM:-$(mktemp -d)}
export SEABORGS_TEST=1
ALL="tear plow table en_table en_tear snap fall reel toss dart bass cafe en_cafe crew gear press lunge calm motor kanji boss title en_title reef vents garden wreck mud burrow code en_code chat en_chat"
[ $# -gt 0 ] && ALL="$*"
mkdir -p "$F" dist
# A recording is as big as the window of the project, whatever --resolution says.
[ -e override.cfg ] && { echo "override.cfg is in the way"; exit 1; }
if [ "${ONLY:-film}" = film ]; then
trap 'rm -f override.cfg' EXIT
export G F
film() {
	rm -rf "${F:?}/$1"; mkdir -p "$F/$1"
	case $1 in calm|motor|bass|crew|gear|*table|kanji|boss|crab|shrimp|giant|*title|reef|vents|garden|wreck|mud|*code|*chat) rate=60;; *) rate=120;; esac
	case $1 in en_*) tongue=en;; *) tongue=cs;; esac
	SHOT=${1#en_} RATE=$rate LANGUAGE=$tongue "$G" --path . --disable-vsync --fixed-fps $rate --write-movie "$F/$1/f.png" -s res://game/source/teaser/shots.gd > "$F/$1/log.txt" 2>&1
	grep -hE 'REFUSED|SCRIPT ERROR' "$F/$1/log.txt" || true
	echo "$1 filmed"
}
export -f film
roll() {      # width, height, shots
	[ -n "$3" ] || return 0
	printf '[display]\nwindow/size/window_width_override=%s\nwindow/size/window_height_override=%s\n' "$1" "$2" > override.cfg
	echo $3 | tr ' ' '\n' | xargs -P "${AT_ONCE:-3}" -I{} bash -c 'film {}'
	rm -f override.cfg
}
if [ "${TALL:-}" = 1 ]; then
	# The table is the game as it is played: it stays wide, build.py sets it into the tall picture.
	roll 1080 1920 "$(echo $ALL | tr ' ' '\n' | grep -vE "table|code|chat" | xargs)"
	TALL=0 roll 1920 1080 "$(echo $ALL | tr ' ' '\n' | grep -E "table|code|chat" | xargs)"
else roll 1920 1080 "$ALL"; fi
fi
[ "${ONLY:-cut}" = cut ] || exit 0
"$G" --headless --path . -s res://game/source/teaser/logo.gd -- "$F/logo.png" > /dev/null
afconvert -f WAVE -d LEI16@44100 docs/web/hudba/fight.m4a "$F/song.wav"
swiftc -O game/source/teaser/encode.swift -o "$F/encode"
for tongue in cs en; do
	LANGUAGE=$tongue "${PYTHON:-python3}" game/source/teaser/build.py "$F" "$F/logo.png" "$F/encode" "dist/clawsh-$([ "${SHORT:-}" = 1 ] && printf novinky || printf teaser)$([ "${TALL:-}" = 1 ] && printf %s -reels || true)$([ $tongue = en ] && printf %s -en || true).mp4"
done
