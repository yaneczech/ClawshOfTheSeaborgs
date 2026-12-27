"""All icons of the game on one labelled sheet: python3 game/source/icon_sheet.py [out.svg]
Names and descriptions come from words_cs.gd and story_cs.gd, so they say what the game says. Every icon is a group with its own id."""
import json, re, sys
from pathlib import Path
from html import escape

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dist/clawsh-ikony.svg"
words = (ROOT / "game/core/words_cs.gd").read_text() + (ROOT / "game/core/story_cs.gd").read_text()
defs = (ROOT / "game/core/defs.gd").read_text()

def table(name):
    """A GDScript dictionary of strings; only the pairs matter."""
    body = re.search(r"^const %s := \{(.*?)\}\s*$" % name, words, re.S | re.M).group(1)
    return {k: json.loads(v) for k, v in re.findall(r'"(\w+)": (\[[^\]]*\]|"[^"]*")', body)}

names, attacks, modules, perks = table("NAMES"), table("ATTACKS"), table("MODULES"), table("PERKS")
owner = {}
for kind, base, bang in re.findall(r'"(\w+)": \{"hp": \d+, "attack": "(\w+)", "bang": "(\w+)"', defs): owner[base] = owner[bang] = names[kind]
used = {}
for perk, icon in re.findall(r'"(\w+)": "(\w+)"', re.search(r"PERK_ICONS := \{(.*?)\}", (ROOT / "game/core/story.gd").read_text()).group(1)):
    used.setdefault(icon, []).append(perks[perk][0])

hit = lambda k: (k, attacks[k][0], (owner[k] + ". " if k in owner else "") + attacks[k][1])
SECTIONS = [
    ("Vlastní útoky korýšů", [hit(k) for k in ["shove", "blast", "snip", "roll", "punch", "slap", "kick", "press", "lunge"]]),
    ("Třesky (jednou za čas, zapření proti nim neplatí)", [("bang", "Třesk", "Ukazatel vzteku. Plní se tím, co tým ztratí.")] + [hit(k) for k in ["plow", "boom", "whirl", "trade", "uppercut", "clap", "tow", "hug", "skewer"]]),
    ("Zbraně do klepeta", [hit(k) for k in ["saw", "harpoon", "hammer", "torch", "eel", "mortar", "catapult", "plunger", "magnet", "bubble"]]),
    ("Stavy a ovládání", [
        ("brace", "Zapření", "Nikdo ho neposune a rána ho bolí o 1 méně."),
        ("stuck", "Přilepený", "Tenhle tah nikam nedojde, útočit může."),
        ("charger", "Nabíječka", "Kdo přijde o obě, prohrál. U korýše znamená další útok."),
        ("out", "Vyřazen", "Došly mu životy. Taky modul, který se ztratí."),
        ("fall", "Pád do propasti", "Tenhle útok ho shodí dolů."),
        ("swap", "Vyměnit modul", "Vezme modul ze země a svůj odloží."),
        ("undo", "Krok zpět", "Vrátí poslední krok, klávesa Z."),
        ("coffee", "Silné kafe", "Výhoda v kampani: v prvním kole mají všichni o krok víc.")]),
    ("Znaky frakcí", [("wreckers", "Vrakaři", "Ozubené kolo s klepetem."), ("abyss", "Hlubináři", "Tlama hlubinné ryby."), ("jelly", "Medúzáři", "Medúza."), ("kelp", "Řasnáči", "Chaluha.")]),
]
known = {one[0] for _, items in SECTIONS for one in items}
files = {p.stem for p in (ROOT / "game/assets/icons").glob("*.svg")}
assert known == files, known ^ files

def wrap(text, most=31):
    lines = [""]
    for word in text.split():
        if len(lines[-1]) + len(word) + 1 > most: lines.append("")
        lines[-1] = (lines[-1] + " " + word).strip()
    return lines

WIDE, CELL, PAD = 4, 380, 48
out, y = [], 150
def label(x, y, size, color, text, bold=False):
    weight = ' font-weight="700"' if bold else ""
    return f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}"{weight}>{escape(text)}</text>'
for title, items in SECTIONS:
    out += [f'<g id="sekce-{items[0][0]}">', label(PAD, y, 26, "#ffb01f", title.upper(), True)]
    y += 28
    for row in range(0, len(items), WIDE):
        tall = 0
        for col, (key, name, about) in enumerate(items[row:row + WIDE]):
            x = PAD + col * CELL
            art = re.search(r"<svg[^>]*>(.*)</svg>", (ROOT / f"game/assets/icons/{key}.svg").read_text(), re.S).group(1).strip()
            out.append(f'<g id="{key}" transform="translate({x} {y})">{art}</g>')
            lines = wrap(about)
            if key in used: lines += wrap("V kampani: " + ", ".join(used[key]) + ".")
            text = [label(x + 112, y + 26, 22, "#f1f3ff", name, True), label(x + 112, y + 46, 13, "#7f86bd", key + ".svg")]
            text += [label(x + 112, y + 70 + i * 21, 16, "#bcc4ec", line) for i, line in enumerate(lines)]
            out.append(f'<g id="popis-{key}">{"".join(text)}</g>')
            tall = max(tall, 70 + len(lines) * 21)
        y += max(tall, 100) + 30
    out.append("</g>")
    y += 34
size = (PAD * 2 + WIDE * CELL, y)
head = f'<svg xmlns="http://www.w3.org/2000/svg" width="{size[0]}" height="{size[1]}" viewBox="0 0 {size[0]} {size[1]}" font-family="Helvetica Neue, Helvetica, Arial, sans-serif">\n<rect id="pozadi" width="100%" height="100%" fill="#14142b"/>\n'
OUT.write_text(head + label(PAD, 84, 44, "#f1f3ff", "Clawsh of the Seaborgs: ikony", True) + "\n" + "\n".join(out) + "\n</svg>\n")
print(OUT, len(known), "ikon")
