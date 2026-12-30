#!/usr/bin/env python3
"""Refresh the download links of the web pages and both readmes from the actual standalone ZIP files."""

from argparse import ArgumentParser
from pathlib import Path
import re

PLATFORMS = ("mac", "windows", "linux")
REPOSITORY = "https://github.com/yaneczech/ClawshOfTheSeaborgs/releases/download"
LINUX = {
    "cs": (
        "Pro Linux", "64 bitů (x86-64)",
        "<p><strong>Linux:</strong> rozbal celý zip a spusť <code>Clawsh.x86_64</code>. "
        "Pokud chybí oprávnění ke spuštění, použij v terminálu <code>chmod +x Clawsh.x86_64</code>. "
        "Soubor <code>Clawsh.pck</code> nech vedle hry (vyžaduje ovladač s Vulkanem).</p>",
        "Mac a Windows", "Mac, Windows a Linux",
    ),
    "en": (
        "For Linux", "64-bit (x86-64)",
        "<p><strong>Linux:</strong> unzip the whole file and run <code>Clawsh.x86_64</code>. "
        "If execute permission is missing, use <code>chmod +x Clawsh.x86_64</code> in a terminal. "
        "Keep <code>Clawsh.pck</code> next to the executable (a Vulkan-capable graphics driver is required).</p>",
        "Mac and Windows", "Mac, Windows and Linux",
    ),
}


def anchor_pattern(platform):
    return re.compile(
        rf'(<a href="){re.escape(REPOSITORY)}/v[^/"]+/Clawsh-[^/"]+-{platform}\.zip("><b>[^<]+</b>)([^<]*?)(</a>)'
    )


def update_page(page, language, version, sizes):
    text = page.read_text(encoding="utf-8")
    if "linux" in sizes and not anchor_pattern("linux").search(text):
        title, architecture, _, _, _ = LINUX[language]
        href = f"{REPOSITORY}/v{version}/Clawsh-{version}-linux.zip"
        new = f'<a href="{href}"><b>{title}</b>{architecture}, {sizes["linux"]} MB</a>'
        text, count = anchor_pattern("windows").subn(
            lambda match: match.group(0) + "\n\t\t" + new, text
        )
        if count != 2:
            raise ValueError(f"{page}: expected two Windows links, found {count}")
    for platform, size in sizes.items():
        href = f"{REPOSITORY}/v{version}/Clawsh-{version}-{platform}.zip"

        def replace(match):
            description = re.sub(r",\s*\d+(?:[.,]\d+)?\s*MB$", "", match[3])
            return f"{match[1]}{href}{match[2]}{description}, {size} MB{match[4]}"

        text, count = anchor_pattern(platform).subn(replace, text)
        if count != 2:
            raise ValueError(f"{page}: expected two {platform} links, found {count}")
    text, count = re.subn(r"(<b data-version>)[^<]*(</b>)", rf"\g<1>{version}\g<2>", text)
    if count != 2:
        raise ValueError(f"{page}: expected two version labels, found {count}")
    if f' {version}</h3>' not in text.split('id="novinky"')[-1]:
        raise ValueError(f"{page}: version {version} is missing from the list of news")
    if "linux" in sizes:
        _, _, instructions, before, after = LINUX[language]
        text = text.replace(before + ".", after + ".")
        if "<strong>Linux:</strong>" not in text:
            pattern = re.compile(r"(<p><strong>Windows:</strong>.*?</p>)")
            text, count = pattern.subn(lambda m: m.group(0) + "\n\t" + instructions, text)
            if count != 1:
                raise ValueError(f"{page}: expected one Windows installation note")
    return text


def update_readme(page, version):
    """The readmes name the release three ways: in words, by its tag and by its files."""
    text = page.read_text(encoding="utf-8")
    for pattern, new in ((r"(vydání|release) \d[\d.]*\d(\]\()", rf"\g<1> {version}\g<2>"),
                         (r"(releases/tag/v)\d[\d.]*\d", rf"\g<1>{version}"),
                         (r"(Clawsh-)\d[\d.]*\d(-\w+\.zip)", rf"\g<1>{version}\g<2>")):
        text, count = re.subn(pattern, new, text)
        if not count: raise ValueError(f"{page}: nothing matches {pattern}")
    return text


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--version", required=True)
    parser.add_argument("--packages", type=Path, required=True)
    parser.add_argument("--platform", action="append", choices=PLATFORMS,
                        help="Refresh selected platforms only (default: all three)")
    args = parser.parse_args()
    if not re.fullmatch(r"[0-9]+(?:\.[0-9]+){1,3}", args.version):
        parser.error("Use a dotted numeric release version, such as 0.5")
    sizes = {}
    for platform in args.platform or PLATFORMS:
        path = args.packages / f"Clawsh-{args.version}-{platform}.zip"
        if not path.is_file() or path.stat().st_size == 0:
            parser.error(f"Missing release package: {path}")
        sizes[platform] = round(path.stat().st_size / 1_000_000)
    pages = {
        args.root / "docs/index.html": "cs",
        args.root / "docs/en/index.html": "en",
    }
    # Validate both pages before writing either.
    updates = {page: update_page(page, lang, args.version, sizes) for page, lang in pages.items()}
    updates |= {page: update_readme(page, args.version) for page in (args.root / "README.md", args.root / "README.en.md")}
    for page, updated in updates.items():
        page.write_text(updated, encoding="utf-8")
        print(f"Updated {page}")
    print("Release links:", ", ".join(f"{p} {s} MB" for p, s in sizes.items()))


if __name__ == "__main__":
    main()
