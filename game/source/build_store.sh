#!/bin/bash
# Makes the game for Microsoft Store: dist/Clawsh-X-store.msix for Partner Center (the store signs it)
# and dist/Clawsh-X-store-zkouska.zip, the same files unpacked, to try them on Windows first.
set -euo pipefail
cd "$(dirname "$0")/../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
# The store refuses a version that begins with zero: 0.3 is 1.3.0.0 there, 1.0 will be 2.0.0.0. The last number belongs to the store.
IFS=. read -r A B C <<< "$V"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
source game/source/eos_build.sh
SNAP="$W/project"
mkdir -p "$SNAP"
rsync -a --exclude='.git/' --exclude='.godot/' --exclude='dist/' --exclude='ComicBubbles/' --exclude='.DS_Store' --exclude='__pycache__/' ./ "$SNAP/"
eos_prepare "$PWD" "$SNAP"
P="$W/Clawsh-store"
D=${STORE_DIR:-"$PWD/dist"}      # STORE_DIR=/path can stage a candidate elsewhere
mkdir -p "$D" "$P/Assets"
touch "$D/.gdignore"      # the pictures for the store are no part of the game
sed "s/@VERSION@/$((A + 1)).${B:-0}.${C:-0}.0/" game/source/store_manifest.xml > "$P/AppxManifest.xml"
"$G" --headless --editor --path "$SNAP" --import --quit > "$D/store-import.log" 2>&1
OUT="$P/LICENCE.txt" "$G" --headless --path "$SNAP" -s res://game/source/release_licences.gd > /dev/null
cp LICENSE.md "$P/LICENCE-HRY.txt"
for one in StoreLogo:50 Square44x44Logo:44 Square150x150Logo:150; do
	sips -s format png -z "${one#*:}" "${one#*:}" game/assets/app_icon.png --out "$P/Assets/${one%:*}.png" > /dev/null
done
"$G" --headless --path "$SNAP" --export-release Store "$P/Clawsh.exe" > "$D/store.log" 2>&1
grep -E 'ERROR|WARNING' "$D/store.log" || true
eos_check "$P" windows
eos_licence "$SNAP" "$P"
rm -f "$D/Clawsh-$V-store.msix" "$D/Clawsh-$V-store-zkouska.zip"
python3 game/source/pack_msix.py "$P" "$D/Clawsh-$V-store.msix"
(cd "$W" && zip -qr -X "$D/Clawsh-$V-store-zkouska.zip" Clawsh-store -x '*.DS_Store')
ls -lh "$D"/*store*
