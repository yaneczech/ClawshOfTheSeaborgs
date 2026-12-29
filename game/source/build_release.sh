#!/bin/bash
# Builds ordinary, non-Steam releases for macOS, Windows and Linux x86-64.
# NOTARY=<profile of notarytool store-credentials> also signs and notarises the Mac app.
# RELEASE_DIR=/path can stage a candidate elsewhere; UPDATE_WEB=0 leaves site sources alone.
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT="$PWD"
source game/source/eos_build.sh
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
N="Clawsh of the Seaborgs"
RELEASE_DIR=${RELEASE_DIR:-"$ROOT/dist"}
W=$(mktemp -d)
cleanup() {
    local status=$?
    if [ "$status" -ne 0 ]; then
        for log in "$W"/logs/*.log; do
            [ ! -f "$log" ] || { echo "Last lines of $log" >&2; tail -30 "$log" >&2; }
        done
    fi
    rm -rf "$W"
    return "$status"
}
trap cleanup EXIT
mkdir -p "$W/project" "$W/mac" "$W/windows" "$W/linux" "$W/logs" "$W/packages" "$RELEASE_DIR"
# All three packages use the same source snapshot. Work outside the synced folder
# so Finder does not attach attributes that codesign refuses.
P="$W/project"
rsync -a --exclude='.git/' --exclude='.godot/' --exclude='dist/' --exclude='ComicBubbles/' \
    --exclude='.DS_Store' --exclude='__pycache__/' "$ROOT/" "$P/"
eos_prepare "$ROOT" "$P"
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$P/project.godot")
APP="$W/mac/$N.app"
"$G" --headless --editor --path "$P" --import --quit > "$W/logs/import.log" 2>&1
OUT="$W/LICENCE.txt" "$G" --headless --path "$P" -s res://game/source/release_licences.gd > "$W/logs/licences.log" 2>&1
"$G" --headless --path "$P" --export-release Mac "$APP" > "$W/logs/mac.log" 2>&1
"$G" --headless --path "$P" --export-release Windows "$W/windows/$N.exe" > "$W/logs/windows.log" 2>&1
"$G" --headless --path "$P" --export-release Linux "$W/linux/Clawsh.x86_64" > "$W/logs/linux.log" 2>&1
chmod +x "$W/linux/Clawsh.x86_64"
if [ -n "${NOTARY:-}" ]; then
    sign_app "$APP" "Developer ID Application"
    codesign --verify --deep --strict "$APP"
    ditto -c -k --keepParent "$APP" "$W/notary.zip"
    xcrun notarytool submit "$W/notary.zip" --keychain-profile "$NOTARY" --wait | tee "$W/logs/notary.log"
    grep -q 'status: Accepted' "$W/logs/notary.log"
    xcrun stapler staple "$APP"
elif [ "$EOS_ON" = 1 ]; then
    sign_app "$APP" -
    codesign --verify --deep --strict "$APP"
fi
for platform in mac windows linux; do
    # Standalone builds must remain independent of Steamworks.
    if find "$W/$platform" \( -iname '*godotsteam*.dll' -o -iname '*godotsteam*.so' \
        -o -iname '*godotsteam*.dylib' -o -iname '*steam_api*' \) | grep -q .; then
        echo "Unexpected Steam runtime in $platform" >&2
        exit 1
    fi
    eos_check "$W/$platform" "$platform"
    eos_licence "$P" "$W/$platform"
    cp "$P/game/source/release_readme.txt" "$W/$platform/CTI ME.txt"
    cp "$P/game/source/release_readme_en.txt" "$W/$platform/READ ME.txt"
    cp "$W/LICENCE.txt" "$W/$platform/"
    cp "$P/LICENSE.md" "$W/$platform/LICENCE HRY.txt"
    (cd "$W/$platform" && zip -qry -X "$W/packages/Clawsh-$V-$platform.zip" . -x '.DS_Store')
done
(cd "$W/packages" && shasum -a 256 "Clawsh-$V-mac.zip" "Clawsh-$V-windows.zip" "Clawsh-$V-linux.zip" > "Clawsh-$V-SHA256.txt")
# Replace only the named release's packages, after all exports have succeeded.
for platform in mac windows linux; do
    mv "$W/packages/Clawsh-$V-$platform.zip" "$RELEASE_DIR/"
done
mv "$W/packages/Clawsh-$V-SHA256.txt" "$RELEASE_DIR/"
cp "$W"/logs/*.log "$RELEASE_DIR/"
if [ "${UPDATE_WEB:-1}" = 1 ]; then
    python3 "$ROOT/game/source/update_downloads.py" --root "$ROOT" --version "$V" --packages "$RELEASE_DIR"
fi
grep -hE 'ERROR|WARNING' "$W"/logs/*.log || true
ls -lh "$RELEASE_DIR/Clawsh-$V-"*.zip "$RELEASE_DIR/Clawsh-$V-SHA256.txt"
