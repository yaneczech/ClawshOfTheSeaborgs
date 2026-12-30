# Steam distribution and Steam Input

GodotSteam **4.24**, using Steamworks SDK **1.65**, is installed in `addons/godotsteam`. The binaries are the official Godot 4.4+ GDExtension download and support the project's Godot 4.8 engine. The included platforms are Windows x86-64, Linux x86-64 (including Steam Deck), and universal macOS (Intel and Apple Silicon). The editor updater is disabled. The library version is pinned so release builds remain reproducible.

Upstream [asset entry](https://godotengine.org/asset-library/asset/2445), [source](https://codeberg.org/godotsteam/godotsteam), and [pinned archive](https://codeberg.org/godotsteam/godotsteam/archive/363010b702c34a454178c80ead87f45127608460.zip).
Archive SHA-256 is `d21d7b7a85afedf3cc3294d27bdaf0748c1e70c50f443de4926dc5af04679d8c`.
The plugin's MIT license is included. Valve's Steamworks redistributables retain their own Steamworks terms.

## Build and local verification

The three **Steam Windows**, **Steam macOS**, and **Steam Linux** presets carry the `steam` feature, the relevant GodotSteam/Steamworks runtime, separate PCK content, and the Steam-managed update mode. The normal Windows/macOS and Microsoft Store presets exclude the Steam runtime.

Automatic Steam initialization is disabled and the project AppID is zero. `steam_pad.gd` initializes the SDK only in a Steam build or editor session with a valid `SteamAppId` received from Steam. In an installation without Steam or without an AppID, SDL gamepad input and the rest of the game work as usual. No `steam_appid.txt` is shipped.

Run the installation and mocked Steam Input checks from the project root:

```sh
godot --headless --path . -s res://game/tests/steam_installation_test.gd
godot --headless --path . -s res://game/tests/steam_input_test.gd
```

All exported Steam executables also accept `-- --steam-self-test`; this local diagnostic confirms that GodotSteam loaded with the required Steam Input API, no hardcoded AppID, disabled automatic initialization and the Steam export feature. It exits without loading the game or modifying player saves.

Use the current Godot version's export templates for all three platforms. On macOS:

```sh
bash game/source/build_steam.sh
```

The script takes one project snapshot for all three platforms, imports it and checks required models, sounds and SDK methods before exporting. It also checks the assets in the exported macOS application. The script generates a new versioned staging directory in `~/Library/Application Support/ClawshSteamBuilds/`, or a custom `STEAM_BUILD_DIR`. The raw depot content lives outside synchronized folders, since macOS File Provider can attach FinderInfo and break signature verification. Logs, licenses, and the Steamworks setup tools accompany it. The script builds all depots without Steam account credentials or AppID, and checks that the macOS signature and native libraries are present.

| Depot | Launch executable |
|---|---|
| Windows x86-64 | `Clawsh of the Seaborgs.exe` |
| macOS universal | `Clawsh of the Seaborgs.app` |
| Linux x86-64 | `Clawsh.x86_64` |

### macOS signing

The Steam macOS preset enables the two entitlements required by the [Steam macOS overlay](https://partner.steamgames.com/doc?q=distribution), disabling library validation and allowing dynamic linker environment variables. Candidate builds are ad-hoc signed locally. For a distribution signature, supply `STEAM_SIGN_IDENTITY` with the publisher's Developer ID Application identity when building. The script signs the nested dynamic libraries and the app using [macos_steam.entitlements](macos_steam.entitlements). Apple notarization and stapling require the publisher's credentials and submission; they are separate from this local staged build.

## Steam Input

The regular build supports the OS/SDL gamepads and Steam's Xbox gamepad emulation. When Godot reports a virtual Steam gamepad, the help identifies it as such. Steam's legacy emulation API cannot tell which physical button has been remapped to a virtual button.

For native bindings the game uses GodotSteam's Steam Input API. The adapter queries the digital and analog actions, their current physical origins, and Valve's glyphs in the installed Steam client. The logical actions are the same ones already used by the board, tutorial, menus and other UI. The custom binding list uses real origins instead of fixed positions on a controller outline. The game checks assignments again during play, including after changing them in the Steam overlay. It displays missing bindings as unbound.

Supported DualShock 4 and DualSense controllers use the selected team RGB colour through GodotSteam's physical input handle. Dedicated hotseat controllers retain their assigned colours; a shared controller follows the human turn. When Steam emulates a virtual Xbox controller and exposes the physical handle mapping, the light still uses the PlayStation device. On release the Steam API restores the user's lighting preference. The Gamepad settings have a Team light toggle. The mocked `team_lights_test.gd` verifies routing and RGB values, and the Steam installation check verifies that the installed binding exposes `getInputTypeForHandle` and `setLEDColor`.

The SDK's overlay callback blocks game inputs while the overlay is open, clears held controls and the focus frame, pauses local matches, and leaves network matches running. The local pause is dismissed normally when returning.

### Configure native bindings for the actual AppID

1. Upload [in_game_actions.vdf](in_game_actions.vdf) as the Steam Input In-Game Actions file and create native official controller configurations under Steamworks Controller Settings when the title has an AppID. Use the single Game action set. It covers the action meanings for both menus and battles.
2. Set the default layouts using the following mappings and publish them for the title's supported controller types. The controller configurations must bind native named actions, including the movement and camera analog actions. A legacy Xbox-only configuration cannot provide physical remapping origins.

| Action | Xbox / Steam Deck | PlayStation | Switch Pro |
|---|---|---|---|
| Confirm | A | Cross | B |
| Back | B | Circle | A |
| Attack | X | Square | Y |
| ModuleAttack | Y | Triangle | X |
| Previous / Next | LB / RB (L1 / R1 on Deck) | L1 / R1 | L / R |
| Hint / Tantrum | LT / RT (L2 / R2 on Deck) | L2 / R2 | ZL / ZR |
| EndTurn | View | Share / Create | − |
| Menu | Menu | Options | + |
| Choose | Left stick | Left stick | Left stick |
| Camera | Right stick | Right stick | Right stick |
| WholeBoard | Right stick click | R3 | Right stick click |
| Chat | Left stick click | L3 | Left stick click |
| Up / Down / Left / Right | D-pad | D-pad | D-pad |

Launch through Steam with the real game's `SteamAppId`. Do not use a different game's AppID. Test actual remapping, unbinding and alternate controller bindings on Xbox, PlayStation, Switch Pro and Steam Deck in the configured Steam build. Verify the menu, pause help, battle HUD and tutorial, including reconnecting and the overlay.

## SteamPipe after AppID and depot allocation

Create one depot for each supported OS in Steamworks, using the launch files above. Generate a real app/depot VDF set from the staged build when the assigned IDs are available. For example, with the assigned IDs stored in shell variables:

```sh
python3 "$BUILD/steamworks/make_steampipe.py" --build "$BUILD" \
    --app-id "$APP_ID" --windows-depot "$WINDOWS_DEPOT" \
    --macos-depot "$MACOS_DEPOT" --linux-depot "$LINUX_DEPOT"
```

This writes app and depot scripts to `$BUILD/scripts`, in SteamPipe Preview mode by default. It neither contacts Steam nor uploads files. Generate with `--upload-mode` only when ready to submit a build, and run SteamCMD separately with the authorized publishing account. No branch is automatically set live. See [SteamPipe](https://partner.steamgames.com/doc/sdk/uploading).

## Other account-side setup

- **Steam Cloud** can use Steam Auto-Cloud without a further SDK implementation. If enabled, set exact patterns for `kampan.json`, `mise.dat` and `zapas.dat` in the Windows root `WinAppDataRoaming`, subdirectory `Godot/app_userdata/Clawsh of the Seaborgs`, OS Cross-Platform. Add a macOS override to `MacAppSupport` with the same subdirectory and a Linux override to `LinuxXdgDataHome` replacing the subdirectory with `godot/app_userdata/Clawsh of the Seaborgs`. Verify the previews and test cross-device synchronization before enabling. The local network session file, hosted match cache, temporary `.new` files and device settings should stay local. Some tutorial and collection progress is currently stored alongside local settings, so this initial Cloud configuration covers campaign and saved battles only. See [Steam Cloud](https://partner.steamgames.com/doc/features/cloud) and [Godot user data paths](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html).
- Configure the store listing, OS availability, Steam Deck review and controller compatibility with the actual app in Steamworks.
- Apple Developer ID notarization and a Steam client launch with the real AppID are still required for final release acceptance. Windows and Linux depot files can be produced and inspected on macOS, but actual native execution there needs the respective systems.

References: [Steam Input origins](https://partner.steamgames.com/doc/api/ISteamInput), [In-Game Actions](https://partner.steamgames.com/doc/features/steam_controller/iga_file), and [gamepad emulation guidance](https://partner.steamgames.com/doc/features/steam_controller/steam_input_gamepad_emulation_bestpractices).
