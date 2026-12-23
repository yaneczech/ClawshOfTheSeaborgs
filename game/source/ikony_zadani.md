# Zadání sady ikon

Nakresli jednotnou sadu 18 ikon pro tahovou taktickou hru *Clawsh of the Seaborgs*. Bojují v ní kyborgičtí korýši s přišroubovanými průmyslovými nástroji. Styl: drsný, mechanický, čistý a sebevědomý. Nikdy roztomilý ani dětinský. Osmileté dítě, které nečte, musí ikony rozeznat ve velikosti 28 px a ve 128 px mají vypadat skvěle.

## Technická pravidla
- 18 samostatných souborů SVG, `width="96" height="96" viewBox="0 0 96 96"`, průhledné pozadí.
- Jediná barva `#ffffff`. Hra si ikony obarví sama. Žádné přechody, stíny, průhlednost, masky, filtry, text ani CSS.
- Plné siluety, ne tenké linky. Nejtenčí část 8 jednotek, mezery aspoň 6 jednotek.
- Kresba vyplňuje plochu 8 až 88 a je opticky vystředěná. Všechny ikony působí stejně těžce.
- Rovné hrany po násobcích 30° nebo 45°, oblouky kruhové, rohy ostré, konce rovné.
- Všechny šipky mají stejný hrot. Pohyb míří doprava, kromě pádu (dolů) a kroku zpět (doleva).
- Nejvýš 4 oddělené tvary na ikonu. Ukaž děj, ne jen předmět.

## Znaky frakcí
Nosí je korýši nastříkané na krunýři, takže musí fungovat jako šablona a připomínat vojenský odznak. Siluety se nesmí plést: jeden je kulatý, druhý špičatý. Nesmí připomínat existující značky, hry ani filmy.
- `wreckers.svg` **Vrakaři**, přístavní šrotová banda: ozubené kolo, nahoře rozevřené jako kousající klepeto se zuby uvnitř.
- `abyss.svg` **Hlubináři**, posádka z propasti: zubatá tlama hlubinného ďasa zepředu, šikmé oči, hřbetní trny. Bez tykadla s kuličkou.

## Útoky
- `shove.svg` Strk: krab odstrčí souseda o pole.
- `blast.svg` Prásk: kreveta luskne klepetem a tlaková vlna odhodí cíl.
- `snip.svg` Cvak: velké klepeto těsně před scvaknutím.
- `roll.svg` Kutálka: poustevníček se v plechovém sudu valí do soupeře.
- `punch.svg` Raz dva: dvě rány pěstí rychle za sebou.
- `saw.svg` Pila: motorová pila z boku, jasně viditelné zuby.
- `harpoon.svg` Harpuna: zásah na dálku, který přitáhne cíl; hrot s protiháky, lano.
- `magnet.svg` Magnet: podkova přitahuje kus železa.
- `bubble.svg` Bublina: cíl uvězněný v bublině.

## Stavy a ovládání
- `brace.svg` Zapřený: nikdo ho neposune, těžký štít.
- `stuck.svg` Přilepený: nemůže chodit, kotva.
- `charger.svg` Nabíječka: blesk.
- `out.svg` Vyřazen: masivní křížek.
- `fall.svg` Pád do propasti: šipka dolů mezerou v podlaze.
- `swap.svg` Výměna modulu: dvě protisměrné šipky.
- `undo.svg` Krok zpět: šipka stočená doleva.

## Odevzdání
Přidej náhled `prehled.html` se všemi ikonami ve 128, 56 a 28 px, bíle na `#22343a`. Prohlédni si ho hlavně ve 28 px, najdi tři nejslabší ikony a překresli je. Hotové soubory patří do `game/assets/icons` pod stejnými názvy.
