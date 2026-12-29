#!/bin/bash
# Puts the plugin for Epic Online Services into addons/eos: the game needs it only to play over the internet.
# It is too big for the repository, so it comes from its author's release, always the same one, and is checked before it is used.
# FROM=/folder takes archives that have been downloaded already.
set -euo pipefail
cd "$(dirname "$0")/../.."
VERSION=3.1.0
COMMIT=705827e9978e97994f90c3cf7cd3923047fa6a50
SITE="https://github.com/3ddelano/epic-online-services-godot/releases/download/$VERSION"
TO=addons/eos
if [ "$(cat "$TO/version.txt" 2>/dev/null || true)" = "$VERSION $COMMIT" ]; then
    echo "EOS $VERSION is here already."
    exit 0
fi
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cat > "$W/sums" <<SUMS
c1e97597d2eedb8f0b1fd8626e26c7639f37f43fdcce97a861bcc97557f1355a  macos.zip
4059b3ae3f79ab3db425205dec127d8f0fbe09b568a6cb9fceb9e10a426db8b6  windows.zip
34954f30b6eade4c021f19e702ceb1589a134becdb8f80bba68dd1857c5c526c  linux.zip
SUMS
mkdir -p "$W/new/bin"
for platform in macos windows linux; do
    name="epic-online-services-godot-$platform-$COMMIT.zip"
    if [ -n "${FROM:-}" ]; then cp "$FROM/$name" "$W/$platform.zip"
    else curl -fL --retry 2 -o "$W/$platform.zip" "$SITE/$name"; fi
done
(cd "$W" && shasum -a 256 -c sums)
for platform in macos windows linux; do
    mkdir "$W/$platform"
    unzip -q "$W/$platform.zip" -d "$W/$platform"
    cp -R "$W/$platform/epic-online-services-godot/addons/epic-online-services-godot/bin/$platform" "$W/new/bin/"
done
A="$W/macos/epic-online-services-godot/addons/epic-online-services-godot"
cp "$A/LICENSE.md" "$W/new/"
# Only the library itself and the computers the game runs on; its scripts and editor pages are not used.
grep -vE '^(ios|android)\.|arm64' "$A/eosg.gdextension" > "$W/new/eosg.gdextension"
rm -f "$W"/new/bin/linux/*arm64* "$W"/new/bin/linux/*Arm64* "$W"/new/bin/windows/*.pdb
echo "$VERSION $COMMIT" > "$W/new/version.txt"
mkdir -p addons .godot
rm -rf "$TO"
mv "$W/new" "$TO"
# Godot 4.8 crashes when it meets the library for the first time in the middle of an import, so it has to know of it from the start.
grep -qsF 'res://addons/eos/eosg.gdextension' .godot/extension_list.cfg || echo 'res://addons/eos/eosg.gdextension' >> .godot/extension_list.cfg
echo "EOS $VERSION is in $TO."
