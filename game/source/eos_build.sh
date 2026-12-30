# Shared by build_release.sh, build_store.sh and build_steam.sh: playing over the internet through Epic Online Services.
# Without eos_credentials.cfg the game is built as before, with the home network only and without Epic's library.
EOS_KEYS=${EOS_KEYS:-eos_credentials.cfg}

# eos_prepare <root> <snapshot>
eos_prepare() {
    rm -rf "$2/addons/eos" "$2/eos_credentials.cfg"
    EOS_ON=0
    if [ ! -f "$1/$EOS_KEYS" ] && [ ! -f "$EOS_KEYS" ]; then
        echo "No $EOS_KEYS: building without games over the internet."
        return
    fi
    bash "$1/game/source/get_eos.sh"
    cp -R "$1/addons/eos" "$2/addons/"
    if [ -f "$1/$EOS_KEYS" ]; then cp "$1/$EOS_KEYS" "$2/eos_credentials.cfg"; else cp "$EOS_KEYS" "$2/eos_credentials.cfg"; fi
    for key in product_id sandbox_id deployment_id client_id client_secret; do
        grep -qE "^$key *= *\"[^\"]+\"" "$2/eos_credentials.cfg" || { echo "$EOS_KEYS: $key is missing" >&2; return 1; }
    done
    # See get_eos.sh: the library has to be known before the first import.
    mkdir -p "$2/.godot"
    (cd "$2" && find addons -name '*.gdextension' | sed 's|^|res://|') > "$2/.godot/extension_list.cfg"
    EOS_ON=1
}

# eos_check <folder> <mac|windows|linux>: the library travels with the game, or not at all
eos_check() {
    local sdk
    case $2 in mac*) sdk=libEOSSDK-Mac-Shipping.dylib;; windows) sdk=EOSSDK-Win64-Shipping.dll;; linux) sdk=libEOSSDK-Linux-Shipping.so;; esac
    for one in "$sdk" '*libeosg*template_release*'; do
        if find "$1" -iname "$one" | grep -q .; then
            if [ "$EOS_ON" = 0 ]; then echo "Unexpected Epic's library in $1" >&2; return 1; fi
        elif [ "$EOS_ON" = 1 ]; then echo "Missing Epic's library ($one) in $1" >&2; return 1; fi
    done
}

# eos_licence <snapshot> <folder>
eos_licence() { if [ "$EOS_ON" = 1 ]; then cp "$1/addons/eos/LICENSE.md" "$2/EOS-plugin-LICENSE.txt"; fi; }

# sign_app <app> <identity, or - for a signature that only holds on this computer> [entitlements]
# Everything inside first, the app itself after that. Godot's own signature leaves Epic's framework invalid.
sign_app() {
    local how=(--force --sign "$2")
    if [ "$2" != - ]; then how+=(--options runtime --timestamp); fi
    xattr -cr "$1"
    while IFS= read -r -d '' one; do codesign "${how[@]}" "$one"; done < <(find "$1/Contents" -type f -name '*.dylib' -print0)
    while IFS= read -r -d '' one; do codesign "${how[@]}" "$one"; done < <(find "$1/Contents" -type d -name '*.framework' -print0)
    if [ -n "${3:-}" ]; then how+=(--entitlements "$3"); fi
    codesign "${how[@]}" "$1"
}
