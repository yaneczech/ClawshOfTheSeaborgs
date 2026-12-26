#!/bin/bash
# Makes the games for friends: dist/*.zip for Mac and Windows. Needs the export templates of the same Godot.
# NOTARY=<profile of notarytool store-credentials> also signs the Mac game with the Developer ID and has Apple notarise it.
set -euo pipefail
cd "$(dirname "$0")/../.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
N="Clawsh of the Seaborgs"
# Built outside the project: a synchronised folder keeps adding attributes that codesign refuses.
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
mkdir -p dist "$W/mac" "$W/windows"
APP="$W/mac/$N.app"
OUT="$W/LICENCE.txt" "$G" --headless --path . -s res://game/source/release_licences.gd > /dev/null
"$G" --headless --path . --export-release Mac "$APP" > dist/mac.log 2>&1
"$G" --headless --path . --export-release Windows "$W/windows/$N.exe" > dist/windows.log 2>&1
if [ -n "${NOTARY:-}" ]; then
	xattr -cr "$APP"
	codesign --force --options runtime --timestamp --sign "Developer ID Application" "$APP"
	codesign --verify --deep --strict "$APP"
	ditto -c -k --keepParent "$APP" "$W/notary.zip"
	xcrun notarytool submit "$W/notary.zip" --keychain-profile "$NOTARY" --wait | tee dist/notary.log
	grep -q 'status: Accepted' dist/notary.log
	xcrun stapler staple "$APP"
fi
rm -f dist/*.zip
for one in mac windows; do
	cp game/source/release_readme.txt "$W/$one/CTI ME.txt"
	cp game/source/release_readme_en.txt "$W/$one/READ ME.txt"
	cp "$W/LICENCE.txt" "$W/$one/"
	cp LICENSE.md "$W/$one/LICENCE HRY.txt"
	(cd "$W/$one" && zip -qry -X "$OLDPWD/dist/Clawsh-$V-$one.zip" . -x '.DS_Store')
done
grep -hE 'ERROR|WARNING' dist/mac.log dist/windows.log || true
ls -lh dist/*.zip
