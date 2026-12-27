#!/usr/bin/env python3
"""Generate SteamPipe build scripts once Steamworks assigns the real IDs.

By default the generated app build runs in Preview mode and cannot upload.
This tool only writes configuration files; it never runs SteamCMD.
"""
from argparse import ArgumentParser
from pathlib import Path
import re


def steam_id(value: str) -> str:
    if not re.fullmatch(r"[1-9][0-9]{0,9}", value) or int(value) > 0xFFFFFFFF:
        raise ValueError(f"Expected a positive Steam ID, got {value!r}")
    return value


def quoted(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def main() -> None:
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--app-id", required=True, type=steam_id)
    parser.add_argument("--windows-depot", required=True, type=steam_id)
    parser.add_argument("--macos-depot", required=True, type=steam_id)
    parser.add_argument("--linux-depot", required=True, type=steam_id)
    parser.add_argument("--build", required=True, type=Path,
                        help="Staged build directory containing content/windows, macos and linux")
    parser.add_argument("--upload-mode", action="store_true",
                        help="Remove Preview flag from generated VDF only; no upload is performed")
    args = parser.parse_args()
    build = args.build.resolve()
    depots = {
        "windows": args.windows_depot,
        "macos": args.macos_depot,
        "linux": args.linux_depot,
    }
    if len(set(depots.values())) != len(depots) or args.app_id in depots.values():
        parser.error("Use three distinct assigned depot IDs, separate from the AppID")
    for platform in depots:
        content = build / "content" / platform
        if not content.is_dir() or not any(content.iterdir()):
            parser.error(f"Missing staged content: {content}")
        if any(content.rglob("steam_appid.txt")):
            parser.error(f"Remove steam_appid.txt from {platform} depot")
    scripts = build / "scripts"
    scripts.mkdir(exist_ok=True)
    for platform, depot in depots.items():
        (scripts / f"depot_{depot}.vdf").write_text(
            f'''"DepotBuild"
{{
    "DepotID" "{depot}"
    "ContentRoot" "{quoted((build / 'content' / platform).as_posix())}"
    "FileMapping"
    {{
        "LocalPath" "*"
        "DepotPath" "."
        "recursive" "1"
    }}
    "FileExclusion" ".DS_Store"
}}
''', encoding="utf-8")
    entries = "\n".join(f'        "{depot}" "depot_{depot}.vdf"' for depot in depots.values())
    (scripts / "app_build.vdf").write_text(
        f'''"AppBuild"
{{
    "AppID" "{args.app_id}"
    "Desc" "Clawsh of the Seaborgs - {quoted(build.name)}"
    "BuildOutput" "{quoted((build / 'output').as_posix())}"
    "ContentRoot" "{quoted((build / 'content').as_posix())}"
    "Preview" "{0 if args.upload_mode else 1}"
    "Depots"
    {{
{entries}
    }}
}}
''', encoding="utf-8")
    print(f"Generated {scripts / 'app_build.vdf'}")
    print("Upload mode requested for the VDF." if args.upload_mode else "Preview mode; no upload.")
    print("No changes have been made to Steamworks.")


if __name__ == "__main__":
    main()
