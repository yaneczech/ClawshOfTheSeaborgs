# Technický popis

## Korýši, moduly a pole
Všechna čísla jsou v `core/defs.gd`.

| Korýš | Životy | Útok | Začíná s |
|---|---|---|---|
| Krab | 5 | Strk: souseda zraní za 1 a odstrčí o 1 do jedné ze dvou stran | Závaží |
| Kreveta | 5 | Prásk: prvního v řadě do 3 polí odhodí o 2, sama rána nezraní | Baterie |
| Humr | 5 | Cvak: souseda zraní za 2 a urve klepeto | Motorová pila |
| Poustevníček | 5 | Kutálka: dovalí se až o 3 volná pole a odstrčí o 1, do čeho narazí. První rána v kole mu ubere o 1 méně | podle výběru |
| Strašek | 4 | Raz dva: souseda zraní dvakrát za 1. Koho vyřadí, po tom smí o krok dál a znovu útočit | podle výběru |

| Modul | Kam | Co dělá |
|---|---|---|
| Motorová pila | klepeto | Druhý útok: soused, 3 zranění |
| Harpuna | klepeto | Druhý útok: do 3 polí zraní za 1 a přitáhne |
| Magnet | klepeto | Druhý útok: do 3 polí (i mimo řadu) vezme soupeři modul ze zad, ležící modul přitáhne až ze 4 |
| Bublinomet | klepeto | Druhý útok: do 3 polí v řadě zavře soupeře do bubliny. Kdo do něj strčí, pošle ho až k nárazu. V bublině se nejde zapřít, praskne nárazem nebo na konci tahu vězně |
| Baterie | záda | Celý tým má o krok víc |
| Závaží | záda | Nikdo ho neposune o víc než 1 pole, ani v bublině |
| Raketový zadeček | záda | Přeletí skály, korýše i propast, přistát musí na volném poli |
| Reaktivní pancíř | záda | Kdo do něj narazí, dostane navíc 2, nositel nic. Pancíř je pak pryč |

Skála zastaví a srazí modul ze zad, propast vyřadí, proud na konci kola odnese o 1 pole všechno, co v něm je. Sopouch na konci každého druhého kola odhodí sousedy o 2, celé to kolo předem bublá. Sasanka zastaví každého; kdo do ní byl vhozen, ten ve svém příštím tahu nikam nedojde.

| Dno | Čím je jiné |
|---|---|
| Útes | proud a propasti, hraje se na něm i první a druhá hra |
| Sopouchy | čtyři sopouchy, málo propastí |
| Sasanky | osm sasanek, proud a propasti |
| Vrakoviště | hodně zdí z trosek a o dva moduly na zemi víc |

Vyvážení na 760 zápasech dvou botů s náhodnými posádkami: korýši vyhrávají 49 až 52 %, moduly 46 až 56 %. Boti hrají mnohem hůř než lidé, čísla jsou jen vodítko.

## Rozhodnutí, která v konceptu nebyla
- Úplně první tah má jen 2 kroky, aby začínající neměl výhodu.
- Kdo je na modul odstrčen nebo odnesen, dostane ho až na začátku svého dalšího tahu.
- Kdo stojí pod padající bednou, chytí ji. Bedna padá každé druhé kolo, stín je vidět kolo předem a proudu se vyhýbá. V první a druhé hře se losuje z pily, harpuny, baterie a závaží, ve volné hře ze všech osmi.
- Proud posouvá nejdřív ty vpředu. Zapřené neodnese.
- Koncept nevypisuje dna. Čtyři jsou navržená kolem polí, která popisuje.
- V posádce nejsou dva stejní korýši, moduly se opakovat smějí.
- Za to, co urve sopouch, nemá body nikdo.
- Cvak, Raz dva a Pila nejdou použít na vlastní. Na vlastní nabíječky nejde útočit ničím.

## Ovládání
Na myš stačí všechno. Klávesy: `1` `2` útok, `Tab` další korýš, mezerník konec tahu, `Z` krok zpět, `Q` `E` a kolečko kamera, `C` vystředit, `F11` celá obrazovka, `Esc` pauza.

## Vzhled
Opotřebované stroje, ne hračky: tlumené barvy, oprýskaný lak, ocel a mosaz, kontrastní světlo. Humor je v situacích a v hláškách palubního počítače, ne v roztomilosti. Bojiště je nejsvětlejší místo obrazu a okolní útes tmavne. Na úvodní obrazovce stojí v dílně na zvedáku pokaždé jiný korýš (nikdy dvakrát po sobě stejný), jedno rameno ho svařuje a druhé mu mění moduly.

Když hra nestíhá 40 snímků za sekundu, sama sníží rozlišení 3D scény (`app.gd`).

## Kde co je
| Složka | Obsah |
|---|---|
| `core/` | Pravidla bez grafiky. Čísla v `defs.gd`, desky v `level_gen.gd`, všechny české texty v `words.gd`. |
| `view/`, `shaders/` | Bojiště, korýši, moduly, efekty a kamera. Přehrávají události z pravidel. |
| `ui/` | Menu, výběr hry, sestavení posádky, ovládání zápasu, výsledek, pauza. |
| `source/` | Generátory pro Blender: `build_models.py` (modely), `build_audio.py` (zvuk). |
| `assets/fonts/` | Sansation a Saira Condensed, licence SIL OFL musí zůstat u hry. |
| `tests/` | Viz níže. |

## Testy
Nastavují `SEABORGS_TEST`, takže nesahají na uložené nastavení hráče. Spouštějí se z kořene projektu.
```bash
GAMES=40 FROM=0 godot --headless --path . -s res://game/tests/rules_test.gd       # pravidla a zápasy dvou botů, náhled = skutečnost
godot --headless --path . -s res://game/tests/compile.gd                          # načte všechny skripty
DIR=/tmp GAME=1 SEED=4 PACE=0.2 godot --path . -s res://game/tests/match_play.gd  # celý zápas v aplikaci, od menu po odvetu
godot --headless --path . -s res://game/tests/crew.gd                             # výběr posádky a dna myší
GAMES=60 FROM=0 godot --headless --path . -s res://game/tests/balance.gd          # řádky ROW: kdo s čím vyhrává
DIR=/tmp godot --path . -s res://game/tests/clicks.gd                             # skutečné kliknutí myší: krok, zpět, strk, výměna, urvání
```
`GAME` je 0 pro první hru 1 pro druhou a 2 pro volnou; u té vybírá dno `BIOME` (`reef`, `vents`, `garden`, `wreck`). Do `DIR` se ukládají snímky obrazovky.

## Co tu není
Pohroma Třesk z konceptu, protože nepatří mezi jednotky, moduly ani dna.

Výprava, online zápas a soupeř řízený počítačem z Bug Bangu jsou odstraněné, protože stály na broučích pravidlech. Původní kód je v commitu `3cde1f3` a v Bug Bangu. Zbylé modely, textury, shadery a zvuky brouků v `assets/`, `shaders/` a `source/build_bugs.py` hra nepoužívá.
