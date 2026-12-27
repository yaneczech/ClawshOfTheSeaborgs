#!/bin/bash
# Export the three Steam depots without Steam SDK credentials or AppID.
# Run on macOS with the Windows, macOS and Linux x86_64 Godot templates.
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT="$PWD"
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
N="Clawsh of the Seaborgs"
WORK=$(mktemp -d)
cleanup() {
    local status=$?
    if [ "$status" -ne 0 ]; then
        for log in "$WORK"/logs/*.log; do
            [ ! -f "$log" ] || { echo "Last lines of $log" >&2; tail -30 "$log" >&2; }
        done
    fi
    rm -rf "$WORK"
    return "$status"
}
trap cleanup EXIT
mkdir -p "$WORK/content/windows" "$WORK/content/macos" "$WORK/content/linux" "$WORK/steamworks" "$WORK/logs" "$WORK/project"
# Export all platforms from one immutable snapshot, even during ongoing work.
P="$WORK/project"
rsync -a --exclude='.git/' --exclude='.godot/' --exclude='dist/' --exclude='ComicBubbles/' \
    --exclude='.DS_Store' --exclude='__pycache__/' "$ROOT/" "$P/"
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$P/project.godot")
"$G" --headless --editor --path "$P" --import --quit > "$WORK/logs/import.log" 2>&1
"$G" --headless --path "$P" -s res://game/tests/steam_installation_test.gd > "$WORK/logs/assets-and-sdk.log" 2>&1
APP="$WORK/content/macos/$N.app"
OUT="$WORK/LICENCE.txt" "$G" --headless --path "$P" -s res://game/source/release_licences.gd > "$WORK/logs/licences.log" 2>&1
"$G" --headless --path "$P" --export-release "Steam Windows" "$WORK/content/windows/$N.exe" > "$WORK/logs/windows.log" 2>&1
"$G" --headless --path "$P" --export-release "Steam macOS" "$APP" > "$WORK/logs/macos.log" 2>&1
"$G" --headless --path "$P" --export-release "Steam Linux" "$WORK/content/linux/Clawsh.x86_64" > "$WORK/logs/linux.log" 2>&1
# A release can be signed locally if the publisher supplies a Developer ID.
# Notarization submission is deliberately separate from this build script.
if [ -n "${STEAM_SIGN_IDENTITY:-}" ]; then
    xattr -cr "$APP"
    while IFS= read -r -d '' library; do
        codesign --force --options runtime --timestamp --sign "$STEAM_SIGN_IDENTITY" "$library"
    done < <(find "$APP/Contents" -type f -name '*.dylib' -print0)
    codesign --force --options runtime --timestamp --sign "$STEAM_SIGN_IDENTITY" \
        --entitlements "$P/game/steam/macos_steam.entitlements" "$APP"
fi
codesign --verify --deep --strict "$APP"
"$APP/Contents/MacOS/$N" --headless -- --steam-self-test > "$WORK/logs/macos-runtime.log" 2>&1
for platform in windows macos linux; do
    folder="$WORK/content/$platform"
    cp "$WORK/LICENCE.txt" "$folder/"
    cp "$P/LICENSE.md" "$folder/LICENCE HRY.txt"
    cp "$P/addons/godotsteam/license.md" "$folder/GodotSteam-LICENSE.txt"
    if find "$folder" -name steam_appid.txt | grep -q .; then
        echo "Unexpected steam_appid.txt in $platform" >&2
        exit 1
    fi
    if ! find "$folder" -iname '*godotsteam*' | grep -E '\.(dll|dylib|so)$' >/dev/null; then
        echo "Missing GodotSteam runtime in $platform" >&2
        exit 1
    fi
    if ! find "$folder" -iname '*steam_api*' | grep -E '\.(dll|dylib|so)$' >/dev/null; then
        echo "Missing Steamworks redistributable in $platform" >&2
        exit 1
    fi
done
cp "$P/game/steam/in_game_actions.vdf" "$P/game/steam/macos_steam.entitlements" "$P/game/steam/README.md" \
    "$P/game/steam/make_steampipe.py" "$WORK/steamworks/"
# File Provider folders can reattach FinderInfo to the signed application.
# Keep the raw upload staging directory on a nonsynchronized local filesystem.
DEST=${STEAM_BUILD_DIR:-"$HOME/Library/Application Support/ClawshSteamBuilds/Clawsh-$V-$(date -u +%Y%m%d-%H%M%S)"}
if [ -e "$DEST" ]; then
    echo "Build destination already exists: $DEST" >&2
    exit 1
fi
mkdir -p "$(dirname "$DEST")"
mkdir "$DEST"
ditto --noextattr "$WORK/content" "$DEST/content"
codesign --verify --deep --strict "$DEST/content/macos/$N.app"
cp -R "$WORK/logs" "$WORK/steamworks" "$DEST/"
grep -hE 'ERROR|WARNING' "$DEST"/logs/*.log || true
echo "Steam build staged at $DEST"
du -sh "$DEST"/content/*
