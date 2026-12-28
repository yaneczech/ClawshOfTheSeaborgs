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
| Houslista | 5 | Facka: souseda (i vlastního) zraní za 1 a posune o 1 pole kolem sebe, stranu si vybere | podle výběru |
| Rak | 5 | Kopanec: souseda zraní za 2 a odskočí o pole dozadu; když nemá kam, zraní jen za 1. Do propasti nikdy neskočí | podle výběru |
| Langusta | 6 | Výpad: zraní za 2 přesně na 2 pole v řadě, i přes korýše, nabíječku a propast. Skála ho zastaví a na souseda nedosáhne | podle výběru |
| Stejnonožec | 7 | Lis: souseda zraní za 1, a když má přímo za sebou skálu, okraj, korýše nebo nabíječku, za 3. Nikým nehne. Za tah ujde jen 2 pole (Baterie a káva přidávají i jemu) | podle výběru |

| Modul | Kam | Co dělá |
|---|---|---|
| Motorová pila | klepeto | Druhý útok: soused, 3 zranění |
| Harpuna | klepeto | Druhý útok: do 3 polí zraní za 1 a přitáhne |
| Kladivo | klepeto | Druhý útok: souseda zraní za 1 a odpálí ho rovně o 2 pole |
| Odpalovací pružina | klepeto | Druhý útok: souseda zraní za 1 a přehodí ho přes sebe na pole hned za zády, i zapřeného. Kamaráda nezraní |
| Hořák | klepeto | Druhý útok: plamen přes 2 pole v řadě, prvního zraní za 2, toho za ním za 1, i vlastního |
| Úhoř | klepeto | Druhý útok: do 2 polí zraní za 1 a přeskočí na všechny vedle cíle, i na vlastní |
| Minomet | klepeto | Druhý útok: přesně na 3 pole, i přes skály a mimo řadu, zraní za 2 |
| Magnet | klepeto | Druhý útok: do 3 polí (i mimo řadu) vezme soupeři modul ze zad, ležící modul přitáhne až ze 4 |
| Bublinomet | klepeto | Druhý útok: do 3 polí v řadě zavře soupeře do bubliny. Kdo do něj strčí, pošle ho až k nárazu. V bublině se nejde zapřít, praskne nárazem nebo na konci tahu vězně |
| Baterie | záda | Celý tým má o krok víc |
| Závaží | záda | Nikdo ho neposune o víc než 1 pole, ani v bublině; Odtah ho přehodí jen těsně za raka |
| Raketový zadeček | záda | Přeletí skály, korýše i propast, přistát musí na volném poli |
| Reaktivní pancíř | záda | Pohltí první přímou ránu; kdo ji dal ze sousedního pole, dostane 1 zpátky. Kdo do něj narazí, dostane navíc 2, nositel nic. Po prvním použití je pryč |
| Lodní vrtule | záda | Útok nebere zbylé kroky, po něm se dá ještě dojít. Kdo o ni útokem přijde, končí jako ostatní |
| Přísavka | klepeto | Druhý útok: chytne se první věci v řadě do 3 polí a přitáhne tě k ní, i přes propast. Soupeře zraní za 1, kamarád a skála jen drží. Přilepený zůstane stát |
| Basová bedna | záda | Kamarádi vedle dávají první ránu útoku o 1 silnější. Sobě nepomůže, dvě bedny se nesčítají, u Třesku nehraje |

**Třesk** (`Battle.fury`, zbraň `bang`) se plní tím, co tým ztratí: život nebo urvaný modul 1, pád do propasti 2. Plný je při 7 (`Defs.FURY`), v souboji a Posledním krabovi při 4. Smí ho použít jeden korýš místo útoku, ukazatel se tím vyprázdní a zapření proti němu neplatí. V první a druhé hře není.

| Korýš | Třesk | Co udělá |
|---|---|---|
| Krab | Buldozer | Souseda zraní za 2, hrne ho až o 4 pole a běží za ním; cestou sbírá moduly |
| Kreveta | Tsunami | Všechny soupeře do 2 polí zraní za 1 a odhodí o 2, vzdálenější dřív |
| Humr | Mlýnek | Všechny soupeře kolem i nabíječky zraní za 3, korýše odhodí o 1 |
| Poustevníček | Stěhování | Vymění si místo a moduly s kýmkoliv kromě vedoucího a nabíječky, pak smí dál chodit a útočit |
| Strašek | Zvedák | Souseda zraní za 4 a odhodí o 3 |
| Houslista | Potlesk | Všechny sousedy otočí kolem sebe o 2 pole, i vlastní; soupeře a jejich nabíječky zraní za 2 |
| Rak | Odtah | Souseda zraní za 3 a přehodí ho přes záda až o 3 pole za sebe |
| Langusta | Špíz | Každého soupeře (i nabíječku) na prvních dvou polích v řadě zraní za 3, svoje mine. Skála ho zastaví |
| Stejnonožec | Objetí | V každém ze šesti směrů vezme prvního soupeře do 2 polí, přitáhne ho vedle sebe (cestou může spadnout do propasti) a pak všechny vedle sebe zraní za 2. Nabíječku jen když stojí hned vedle |

| Zásoba | Co udělá hned po šlápnutí |
|---|---|
| KPZ | vrátí až 2 životy; kdo je zdravý, nechá ji ležet |
| Energeťák | o 2 kroky víc v tomhle tahu |
| Lepidlo | korýš je zapřený do svého dalšího tahu, chodit a útočit může dál |
| Espresso | celý tým má o 2 body blíž k Třesku; v první a druhé hře, kde Třesk není, nepadá, a kdo už má plno, nechá ho ležet |

Zásoby (`Defs.SUPPLIES`) leží v `Battle.loose` jako moduly, ale nikdo je nenosí, magnet je nebere a do skladu kampaně nejdou. Kdo na nich stojí, dostane je na začátku svého tahu.

Skála zastaví a srazí modul ze zad, propast vyřadí, proud na konci kola odnese o 1 pole všechno, co v něm je. Sopouch na konci každého druhého kola odhodí sousedy o 2, celé to kolo předem bublá. Sasanka zastaví každého, zbylé kroky tím propadnou; kdo do ní byl vhozen, ten ve svém příštím tahu nikam nedojde, ani útokem (Kutálka jen na souseda, Buldozer hrne, ale neběží). Přilepený poustevníček se nesmí ani stěhovat. Co udělá moře na konci kola (proud, sopouchy i vařící voda), to se vyhodnotí najednou: kdo zmizí spolu, má remízu.

| Dno | Čím je jiné |
|---|---|
| Útes | proud a propasti, hraje se na něm i první a druhá hra |
| Sopouchy | čtyři sopouchy, málo propastí |
| Sasanky | osm sasanek, proud a propasti |
| Vrakoviště | hodně zdí z trosek a o dva moduly na zemi víc |

Vyvážení na 303 zápasech dvou botů s náhodnými posádkami: korýši vyhrávají 46 až 55 %, nové zbraně 48 až 54 %, ostatní moduly většinou 45 až 59 %. Reaktivní pancíř byl nejslabší (37 %), proto teď pohlcuje i přímou ránu: v cíleném měření na 233 zápasech má 52 %, předtím 45 %. Boti hrají mnohem hůř než lidé, čísla jsou jen vodítko.

Třesk na 1000 zápasech: 1,7 použití za zápas, korýši vyhrávají 46 až 53 % (nejméně humr, nejvíc kreveta). Kdo po třech kolech vede na životy, vyhraje 69 %, bez Třesku 71 %. **Na obraty tedy skoro nemá vliv**, přidává hlavně velké okamžiky. Úspěšnost misí se na 60 pokusech nezměnila (měřené Fronta na čísla, Podatelna a Záruční podmínky).

Lodní vrtule na 800 zápasech: vyhrává 49 %, ostatní moduly 45 až 57 % (nejméně pancíř, nejvíc harpuna). Po útoku ji boti použijí jen asi každý druhý zápas.

Odpalovací pružina hází jen hned za záda: ve dvou měřeních po 800 zápasech vyhrává 53 a 56 %, patří tedy k silnějším.

Přísavka na 640 zápasech: vyhrává 47 %. Boti s ní útočí ze všech klepet nejčastěji, zhruba ve čtvrtině případů se přitáhnou ke skále.

Basová bedna na 800 zápasech: vyhrává 50 %. Boti ji využijí asi v každém třetím zápase, stavět se k ní cíleně moc neumějí.

Houslista na 800 zápasech: vyhrává 52 %, ostatní 45 až 53 % (nejméně poustevníček). S Fackou o 2 pole to bylo 56 %, proto posouvá jen o 1. V kampani se přidá po Polední pauze.

Rak na 480 zápasech: vyhrává 46 %, ostatní 45 až 55 %. V kampani se přidá po Frontě na čísla.

Stejnonožec na 600 zápasech botů: se 6 životy vyhrával 47 %, se 7 vyhrává 51 % (±2), proto jich má 7. Lis za 2 místo za 1 dal 49 %, třetí krok 54 %, a s ním by už nebyl těžkou vahou. V kampani se přidá po Závodní jídelně nebo Podnikové školce.

Langusta na 600 zápasech botů: se 4 životy vyhrávala 42 %, s 5 47 %, se 6 vyhrává 52 % (±2), proto jich má 6. Výpad za 3 místo za 2 dal při 4 životech jen 46 %. V kampani se přidá po Přepážce číslo 7.

## Režimy
Čísla jsou v `Defs.MODES`, cíle vyhodnocuje `Battle.beaten()` a `settle()`.

| Režim | Hráči | Posádka | Čím se liší |
|---|---|---|---|
| Zápas | 2 | 3 | nabíječky, tři vyřazení, 12 kol |
| Souboj | 2 | 1 | 2 různé útoky za tah, 3 moduly v kapse, o 4 životy víc, bedna každé kolo |
| Poslední krab | 2 až 4 | 1 | 2 útoky, 2 moduly v kapse, od 3. kola vře voda od kraje (2 zranění) |
| Šrotovné | 2 | 3 | urvaný modul 1 bod, vyřazení 2 body, do 7 bodů, bedna každé kolo |
| Král hromady | 2 | 3 | kdo má na konci kola uprostřed víc korýšů, má bod, do 4 bodů |

Férovost změřená na zápasech počítačů: souboj 24 : 24, tři hráči 23 : 22 : 19, čtyři hráči 11 : 12 : 13 : 12.

**Počítač** (`core/brain.gd`) má tři úrovně, 0 až 2. Vyšší porazí o stupeň nižší asi ve dvou třetinách zápasů. Přemýšlí ve vlastním vlákně a útok předem ukáže šipkou.

## Kampaň
Mise jsou v `core/campaign.gd`, příběh a všechny texty kampaně v `core/story_cs.gd` a `core/story_en.gd`. Ukládá se do `user://kampan.json`. Navíc proti režimům umí mise cíle „vydrž do kola“, „dojdi na pole“ a „vyřaď vedoucího“, posily a sedm výhod (`Defs.PERKS`). Sklad unese nejvýš 10 modulů. Střední počítač v roli hráče vyhraje podle mise zhruba 40 až 90 % pokusů. Poslední mise je jen pro toho, kdo odmítne vyrovnání.

## Komiks a hlášky
Velký nápis přijde jen u urvání, nárazu, vyřazení a pádu, bublina s hláškou občas. Vypíná se v pauze i v nastavení (Komiks). Tvary vyrábí `source/build_comics.py` ze složky `ComicBubbles/`: přebarví je do palety hry a vyhodí anglická slova. Ovál bubliny kreslí skript sám, aby byl pravidelný. Hlášky jsou ve `words_cs.gd` a `words_en.gd` (`QUIPS`, `SHOUTS`, `COMPUTER`). Předlohy jsou sada od Graphicooku s licencí pro komerční užití; samotná sada do repozitáře nepatří.

## Rozhodnutí, která v konceptu nebyla
- Úplně první tah má jen 2 kroky, aby začínající neměl výhodu.
- Kdo je na modul odstrčen nebo odnesen, dostane ho až na začátku svého dalšího tahu.
- Kdo stojí pod padající bednou, chytí ji. Bedna padá každé druhé kolo, stín je vidět kolo předem a proudu se vyhýbá. Zhruba každá druhá bedna nese zásobu, a když na zemi leží 5 a víc modulů, tak každá. Jinak se losuje z toho, čeho je ve hře nejmíň: ve druhé hře z pily, harpuny, kladiva, hořáku, baterie, závaží a KPZ, ve volné hře ze všeho (`Battle.next_drop()`).
- Proud posouvá nejdřív ty vpředu. Zapřené neodnese.
- Koncept nevypisuje dna. Čtyři jsou navržená kolem polí, která popisuje.
- V posádce nejsou dva stejní korýši, moduly se opakovat smějí.
- Za to, co urve sopouch, nemá body nikdo.
- Cvak, Raz dva a Pila nejdou použít na vlastní. Na vlastní nabíječky nejde útočit ničím.

## Ovládání
Na myš stačí všechno. Klávesy: `1` `2` útok, `3` Třesk, `Tab` další korýš, mezerník konec tahu (dokud může někdo ještě něco udělat, chce stisknout dvakrát), `Z` krok zpět, kolečko nebo sevření dvou prstů přiblíží k místu pod kurzorem, pravé tlačítko s tažením nebo `W` `A` `S` `D` a šipky posunou desku, `Q` `E` a prostřední tlačítko ji otočí, `C` celé hřiště, `F11` nebo `Alt+Enter` celá obrazovka, `Esc` pauza. Dokud někdo může něco udělat, dotaz na konec tahu ho i jmenuje (`BattleView.still_able()`).

Nabídky jdou projít i bez myši: šipky vedou rámeček, `Enter` potvrdí, `Q` a `E` mění volbu. Je to stejné vedení jako u ovladače (`Pad.keys`), jen bez značek jeho tlačítek. Když vede rámeček, je zlatě vyplněné jen to, na čem stojí, a hlavní tlačítko má zlatý okraj.

**Gamepad** (`ui/pad.gd`, `view/pad_board.gd`) zvládne celou hru. Rozložení je to obvyklé u tahových taktik na konzolích:

| Xbox | PlayStation | V zápase | Na ostatních stránkách |
|---|---|---|---|
| levá páčka, kříž | totéž | kurzor po polích; nový stisk na kraji sáhne po drobnosti v útesu | rámeček na další věc |
| A | křížek | jít, udeřit, vyměnit | potvrdit |
| B | kolečko | zrušit, jinak krok zpět | zpět |
| X, Y | čtverec, trojúhelník | první a druhý útok, kurzor skočí na nejbližšího soupeře, další stisk na dalšího | |
| RT | R2 | Třesk | |
| LB, RB | L1, R1 | další korýš | měnit vybranou volbu |
| View, podržet | Create | konec tahu; při držení ukáže, co přinese | |
| LT | L2 | tlačítko v kartě učitele, zastoupení kamaráda | |
| Menu | Options | pauza | hlavní tlačítko |
| pravá páčka | totéž | otočit a přiblížit, stisk celé hřiště | |

- Ikonky tlačítek (`ui/glyph.gd`) jsou vidět, jen když se na gamepad sahá, a jen u toho, co dělají. Jsou jednobarevné, protože barvy patří hráčům, a nikdy větší než text vedle. Pohyb myší nebo klávesa je hned schová.
- Xbox nebo PlayStation pozná podle ovladače, změnit to jde v nastavení na záložce Ovladač (Značky tlačítek). DualShock 4 a 3 mají na malých tlačítkách slova, takže je má i hra (`Pad.words`).
- Konec tahu platí jen z nového stisku na desce: co se drželo z pauzy, při změně hráče nebo při ztrátě okna, se zapomene (`PadBoard.calm()`), a B ho vždy zastaví. V nastavení ho jde změnit na dva stisky.
- LB a RB přeskakují, kdo už nic nezmůže (`BattleView.beside()`), stejně tak Tab. Když útok dosáhne na víc cílů, stojí u nich, které tlačítko vede na další. Útok na dvě strany (Strk, Facka, Potlesk) se po A zeptá na směr: vybere ho kříž nebo levá páčka, další A potvrdí.
- Vibrace (`Pad.feel()`): výběr, zásah, náraz, utržení, nacvaknutí, pád, Třesk. Sílu, rychlost kamery, mrtvou zónu a směr přiblížení má záložka Ovladač.
- Odpojí se ovladač, který držíš? Zápas u jednoho počítače se zastaví a řekne proč. Po síti se hraje dál.
- Stránka Ovladač (`ui/pad_screen.gd`, ze záložky Ovladač, tlačítko Rozložení) kreslí jeho siluetu s popsaným mapováním. Co držíš, se rozsvítí, takže poslouží i jako zkouška ovladače. Popisky jsou v `Words.PAD_MAP`.
- Stránky o gamepadu nevědí: `Pad` si posbírá všechny `Chip`, posuvníky a barvy, zbytek mu dá `SeaPage.targets()`. Vybraná věc leží pod myší, kterou zastupuje `Ui.mouse()`; nová stránka se proto ptá na `Ui.mouse(self)`, ne na myš.
- Text, který mluví o myši, má obě znění: `{Klikni na|Vyber páčkou}`, vybírá `Words.by()`.

## Vzhled
Kyberpunkoví korýši, ne hračky: lesklé kompozitové pláty s mezerami, pod nimi tmavá mechanika a kabely, popisky a čárové kódy, svítící oči a porty, kontrastní světlo. Humor je v situacích a v hláškách palubního počítače, ne v roztomilosti. Bojiště je nejsvětlejší místo obrazu a okolní útes tmavne. Na úvodní obrazovce stojí v dílně na zvedáku pokaždé jiný korýš (nikdy dvakrát po sobě stejný), jedno rameno ho svařuje a druhé mu mění moduly z magnetických doků na stěně; obrazovka nad nimi ukazuje, co se nasazuje. Modul má v doku, v rameni i na korýši tutéž velikost (`MenuScreen.hang()`), rameno ho cestou jen natáčí (`RobotArm.twist()`). Model dílny je `garage()` v `source/build_models.py`, světla a barvy jsou `Casing`, `Hull`, `Deck`, `Strip`, `Neon` a `Bar` v `view/coat.gd`.

### Korýši a moduly
- Každý druh drží stavbu skutečného zvířete: krab je širší než delší a má jedno obří klepeto, kreveta je vysoká a zlomená v zádech, humr nízký a dlouhý, poustevníček nese stočenou ulitu strašek drží kyj zdvižený před sebou a houslista má oči na stožárech a klepeto s reproduktory, větší než on sám. Rak má ocas zdvižený jako jeřáb a na zádech nádrž se sladkou vodou, protože do moře nepatří. Stejnonožec je nízká kupole z překrytých článků s trojúhelníkovýma očima bez stopek a místo levého klepeta má lis. **Na bojišti se poznají podle siluety**, detail je až pro zblízka.
- Barvu týmu nese lak (`Paint`, `Guard`): Vrakaři oranžová, na špičkách korálová; Hlubináři modrá, na špičkách tyrkysová. Světlé pláty (`Bone`) a tmavé vnitřnosti (`Guts`) mají oba týmy stejné.
- Moduly jsou limetkové s purpurovým světlem, aby nepatřily ani jednomu týmu a byly vidět na zemi i na korýši. Na zádech se kreslí o něco menší (`Gadget.WORN`).
- Zásoby jsou bílé s purpurovým znakem a na zemi mají růžový kroužek (moduly světlý).
- Barvy, lesk a opotřebení materiálů jsou v `coat.gd`. Povrch dávají tři textury: `borg_sheet.png` (spáry, škrábance, bradavky krunýře v kanálech R, G, B), `borg_guts.png` a `borg_decals.png` (16 samolepek v mřížce 4 × 4). Předlohy nakreslil Codex, zadání je v `source/textures/prompts.txt`.

### Hra po síti
`core/link.gd` spojuje počítače přes TCP, hostitel přeposílá. Každý počítač hraje stejná pravidla ze stejného `seed`, takže se posílají jen příkazy z `BattleView.issue()` a k nim `Battle.checksum()`. Když součet nesedí, zápas skončí hláškou. Při změně pravidel nebo zpráv zvyš `Link.PROTOCOL`, jinak se potkají verze, které si nerozumí.

**Výpadek a návrat.** Každý host dostane při vstupu lístek (`Link.tickets`, u něj `user://misto.json`), podle kterého se mu vrátí jeho místo. Komu vypadne spojení, volá 90 s sám zpátky (`App.RECALL`). Hostitel na něj 60 s čeká (`App.WAIT`), pak hraje počítač; vrátit se jde i potom. Vracející se dostane celou desku i tahy, které jdou ještě vzít zpět (`BattleView.latest()`, `Link.wrap()`). Hostitel si zápas ukládá do `user://stul.dat` a po pádu ho znovu otevře. Kdo za koho hraje, rozhoduje jen hostitel (`App.mind_seats()`) a ostatním to říká zprávou `seats`.

Všechno přijaté se před použitím kontroluje (`Link.fair_*`).

### Fanoušci
Na útesu za hřištěm a po stranách sedí publikum (`view/crowd.gd`), každý v barvě nejbližšího týmu. Místa vybírá `BoardTerrain.pick_benches()`: ne na hřišti, ne na svahu a ne před drobností; porost jim ustoupí. Skákání, kývání a schovaná hlava jsou v `shaders/crowd.gdshader`, takže stojí jen pár vykreslení. Pravidel se nedotýkají, na cvičišti nejsou a v Grafice se dají vypnout. Jeden z nich občas něco vykřikne (`Words.CROWD`), když jsou zapnuté bubliny.

### Drobnosti v útesu

Kolem hřiště žije sedm věcí, které se ozvou, když se na ně klikne: hřebenatka, plechovka s nájemníkem, hvězdice, kotva, pneumatika s rybkou, ježek a občas proplouvající gumová kachnička (`view/toy.gd` každá zvlášť, `view/toys.gd` všechny dohromady). Místo očí mají čočky a část těla vyměněnou; díly staví `source/toys.py`. Platí pro ně:

- **Neruší.** Samy se skoro nehýbou, prozradí je jen zavrtění pod myší. Hřiště a panely mají vždycky přednost.
- **Neovlivní zápas.** Nesahají na `Battle` a nic neposílají po síti, každý je vidí jen u sebe. Dají se zkoušet i během cizího tahu.
- **Jsou vidět.** Místa vybírá `BoardTerrain.pick_nooks()` tam, kde je nezakryje hřiště ani panely, a rostliny se jim vyhnou.
- **Do ničeho nenarazí.** Kachnička si před cestou zjistí, co na trase stojí (`BoardTerrain.roof()`), a včas nad to vystoupá.

Každý další klik je další výstup téhož vtipu (`acts` ve `Words.TOYS`), po posledním se začíná znovu.

Rozehraný zápas ukládá `core/saved.gd` po každé akci do `user://zapas.dat`, rozehranou misi zvlášť do `user://mise.dat`. Ukládá se celý stav: `Battle.pack()` bere všechny proměnné kromě těch v `PASSING`, takže nová proměnná v `Battle` nebo `Borg` se uloží sama, pokud drží jen obyčejná data. Hru po síti ukládá jen hostitel (`user://stul.dat`), cvičení se neukládají. Soubor, který nesedí s otiskem nebo který tahle verze nezná, se tiše ignoruje.

Co už hráč našel, se ukládá do nastavení (`found`) a ukazuje na stránce Nálezy v menu (`ui/finds_screen.gd`). Nová drobnost = klíč v `Toy.KINDS`, tělo v `Toy.setup()`, pohyb v `Toy.poke()`, texty ve `Words.TOYS` a místo v `pick_nooks()`.

### Pravidla UI
- Všechny celé obrazovky mají stejnou kostru (`Ui.frame()`, `SeaPage.heading()`, `SeaPage.foot()`): nadpis vlevo nahoře, cesty ven vlevo dole, hlavní tlačítko vpravo dole. Enter ho zmáčkne, Esc jde zpět.
- Neon něco znamená: tyrkysový okraj (`Ui.AQUA`) jde kliknout, plná zářící plocha je vybraná nebo hlavní akce. Text a plocha pod ním nesvítí. Nejmenší text ke čtení má 24 bodů.
- Přepínač s víc možnostmi je `Chip` typu `dial`, zapnuto a vypnuto je `switch`.
- Náhled korýše má pro každý druh vlastní úhel a záběr (`Portraits.FACES`), aby se poznal i ve čtverci 88 bodů.
- Barvy útesu patří okolí, písek na desce zůstává klidný. Kolonie korálů se liší odstínem podle místa (`vary` v `Coat.LOOK`).
- Šestiúhelník patří jen bojišti. UI je pravoúhlé, na mřížce po 8 bodech, a jediný řez je vpravo dole v úhlu pole (`Ui.CUT`).
- V zápase jsou dva sloupce široké 320 bodů (`BattleHud.COLUMN`) a mezi nimi volná plocha.
- Barva ovládání je barva hráče na tahu. Červená znamená zranění, bliká to, co akce spotřebuje nebo ubere.
- Akční body: krok 1, útok 1 a zbylé kroky útočníka propadnou (`Borg.points()`). Body patří jednomu korýši a půjčit je nejde, proto se nikde nesčítají: ukazatel vlevo dole patří vybranému, linka na kartě každému zvlášť. Krátké dílky jsou kroky, dlouhé útoky (`Borg.budget()`).
- Ikony jsou bílé SVG v `assets/icons/`, barví je `Ui.icon()`. Kreslí se v Glyphs, v `source/clawsh-ikony.glyphs`: čtverec 96 bodů je 960 jednotek. Po uložení `python3 game/source/icon_font.py` přepíše jen ta SVG, která se změnila; hra čte dál SVG. `build_icons.py` je předchůdce a bez `--force` už nic nepřepíše. Přehled všech s popisky vyrobí `python3 game/source/icon_sheet.py` do `dist/clawsh-ikony.svg`. Útoky, stavy, ovládání a znak Vrakařů kreslí `source/build_icons.py`, tvary vycházejí z návrhu uživatele. Znaky ostatních frakcí jsou samostatné kresby.

Znak se jménem a barvu si hráč vybírá zvlášť; pravidla znají jen čísla týmů. Kdo co nosí, drží `Ui.flags` (znak) a `Ui.tones` (barva), z nich jsou `Ui.MARKS` a `Ui.SIDES`, nastavuje to `Ui.wear()`. Barvu vybírají čtverečky `ui/dyes.gd`. Portrét v jiné než obvyklé kombinaci vyfotí `Portraits` až ve chvíli, kdy je potřeba. Kampaň, cvičiště a menu mají pevné pořadí.

Znaky frakcí jsou `wreckers.svg`, `abyss.svg`, `jelly.svg` a `kelp.svg`; Medúzáři jsou fialoví a Řasnáči zelení. Do laku je kreslí `borg.gdshaderinc` (kde a jak velké: `Coat.MARK`), takže se odírají spolu s ním. Stačí vyměnit SVG a změní se všude.

### Nové verze
Při startu se hra jednou zeptá GitHubu na poslední vydání (`core/updates.gd`) a novější verzi nabídne v menu tlačítkem na stránku se stažením. Sama nic nestahuje. Vypíná se v nastavení. Štítek vydání musí být číslo verze, třeba `v0.2`, a stejné musí být v `project.godot` i `export_presets.cfg`.

### Microsoft Store
`source/build_store.sh` udělá `dist/Clawsh-X-store.msix` pro Partner Center a `dist/Clawsh-X-store-zkouska.zip`, stejné soubory rozbalené na zkoušku ve Windows. Hra se vyváží nastavením `Store` s vlastností `store`, podle které `Updates.store` vypne hlídání nových verzí. Store nebere verzi od nuly, takže 0.4.1 je tam 1.4.1.0. Nepodepisuje se, podepíše ji Store. Texty a odpovědi do formuláře jsou v `source/store_listing.md`.

### Nastavení

Pauza a nastavení jsou jedna stránka (`ui/pause_screen.gd`) se záložkami Hra, Ovládání, Pravidla a Grafika. V zápase nejdřív řekne, o co se právě hraje (`Words.goal()`). Pro pohodlí jsou tu dvě volby: **Text v zápase** zvětší vše přes hřiště o pětinu (`BattleHud.enlarge()`) a kamera kvůli širším sloupcům poodstoupí a **Pohyb obrazu** vypne otřesy, houpání kamery, zpomalené záběry a blikání (`Stage.calm`). Nový efekt, který trhá obrazem nebo bliká, se musí na `Stage.calm` ptát.

Popisky nad deskou se neumisťují napevno: `BattleHud.clear_spot()` vybere místo, kde nezakryjí panely (`panels()`), životy, korýše ani šipky (`marks`). Co nového se nad deskou nakreslí a nemá se zakrýt, patří do `marks`.

## Grafika
Nastavení je v `view/picture.gd` (volby, čtyři stupně kvality, použití) a `ui/picture_screen.gd` (stránka, otevírá se z pauzy i z nastavení v menu). Ukládá se s ostatním nastavením. „Vysoká“ je výchozí vzhled hry. „Bez okrajů“ je jen na Windows a Linuxu, „Celá obrazovka“ tam zabere monitor výhradně pro hru. Světlo se stínem zakládej přes `Picture.shadow()`, jinak ho nastavení nevypne.

Při rozlišení scény „Automaticky“ si hra sama ubere, když nestíhá 40 snímků za sekundu (`Picture.tire()`): nejdřív rozlišení až na 60 %, pak vyhlazení hran, nakonec stíny v koutech. Zkouší to `tests/picture_test.gd`.

Co grafická karta kreslí poprvé, na tom se obraz na chvíli zastaví. Proto `Fx.rehearse()` odehraje za oponou každý efekt jednou pod dnem a od každého druhu materiálu si jeden nechá. Nový druh efektu tam připiš.

## Jazyky
Hra mluví česky a anglicky. Napoprvé si vybere podle systému (čeština a slovenština dostanou češtinu, ostatní angličtinu), pak platí volba v nastavení (`language`), přepíná se jen z menu, ne během zápasu.

Kód čte texty jen přes `Words` a `Story`. Samotné věty jsou ve `words_cs.gd`, `words_en.gd`, `story_cs.gd` a `story_en.gd` a tabulky musí mít stejný tvar, hlídá to `tests/words_test.gd`. Vtipy se nepřekládají doslova, každý musí fungovat ve svém jazyce; hlášek může být v každém jazyce jiný počet. Další jazyk = dva nové soubory a řádek ve `Words.LANGUAGES`. Testy mluví česky, anglicky s `SEABORGS_LANG=en`.

## Kde co je
| Složka | Obsah |
|---|---|
| `core/` | Pravidla bez grafiky. Čísla v `defs.gd`, desky v `level_gen.gd`, počítačový soupeř v `brain.gd`, síť v `link.gd`, kampaň v `campaign.gd`, texty přes `words.gd` a `story.gd` (viz Jazyky). |
| `view/`, `shaders/` | Bojiště, korýši, moduly, efekty a kamera. Přehrávají události z pravidel. |
| `ui/` | Menu, výběr hry, hra po síti, sestavení posádky, ovládání zápasu, výsledek, pauza, mapa kampaně, příběh a výběr výhod. |
| `source/` | Generátory pro Blender: `build_models.py` (kulisy a spuštění), `crew.py` (korýši a vedoucí), `modules.py` (moduly), `kit.py` (společné díly: pláty, kabely, čočky, samolepky), `build_audio.py` (zvuky rozhraní a prostředí; zvuky soubojů jsou vrstvené nahrávky, viz Hudba a zvuky), `build_comics.py` (komiksové tvary, bez Blenderu), `build_icons.py` (ikony, bez Blenderu), `build_pads.py` (obrysy gamepadů z CC0 kreseb v `source/pads/`, bez Blenderu), `build_logo.py` (logo `assets/logo.svg` z předlohy v `source/logo/`, bez Blenderu; `neon.*` je záložní návrh). |
| `assets/fonts/` | Sansation a Saira Condensed, licence SIL OFL musí zůstat u hry. |
| `tests/` | Viz níže. |

## Hudba a zvuky

V Nastavení a nápovědě na záložce Hra přepíná Zvukový výstup tři možnosti. Stereo přehrává původní nahrávky. Sluchátka 3D používají předem zpracované soubory `phones_music_*.ogg` i širší prostorové vrstvy `phones_sea_*.ogg`. Domácí kino zachovává původní stereo v předních kanálech a do vícekanálového výstupu přidává tiché, zpožděné a pásmově omezené odrazy. Na dvou kanálech přehraje původní stereo. Samostatný diskrétní mix 5.1 ani 7.1 se neukládá. Změna výstupu zachová pozici skladby. Hlasitost prostředí teď řídí posuvník Zvuky.

Pro běžné hraní i export stačí soubory v repozitáři. Generování běží mimo Godot v Pythonu 3.12 s numpy, scipy, soundfile a imageio-ffmpeg. Spouští se z kořene projektu.

- `python game/source/sea_audio.py /cesta/ke/cc0` čte původní WAV a pět HQ náhledů pojmenovaných číslem nahrávky s příponou .mp3. Ověřené zdroje uvádí [seznam](assets/audio/zdroje.md). Každý typ korýše i vedoucí má čtyři varianty kroků. Nad původním mořem hraje podle skladby jedna ze šesti 72sekundových smyček a občasný detail v náhodném intervalu.
- `IEM_VST="/Library/Audio/Plug-Ins/VST/IEM" python game/source/spatial_audio.py` vyžaduje navíc dawdreamer 0.9.0 a VST2 pluginy [IEM 1.16.0](https://plugins.iem.at/download/). Skladba hraje ze dvou reproduktorů v úhlu ±45° s tichými odrazy místnosti (RoomEncoder bez přímé cesty), obojí přes BinauralDecoder. Nad 145 Hz se nepřimíchává žádné původní stereo: rušilo se s prostorovou složkou a hudba zněla zahuhlaně. Společný ekvalizér pro obě uši vrací, co model hlavy ubere, a jemná korekce podle skutečného spektra každé skladby zachovává její barvu včetně basů. Skript vyrobí šest skladeb, vypíše potřebnou korekci hlasitosti a rozdíly proti stereu po pásmech. Špičky chrání jednotná změna zisku bez saturace. Přepínač `--sea` stejným postupem zpracuje šest bezespárých vrstev moře s virtuálními zdroji ±80° a výraznějšími odrazy. Žádné pluginy se nepřibalují.
- `SOUNDS=/cesta/ke/cc0 ONLY=outboard,recoil python game/source/build_audio.py` obnoví tři nahrané varianty lodního šroubu a katapultu z HQ náhledů (249755, 94127, 667279) a místních CC0 vrstev; používá `afconvert` na macOS.
- `godot --headless --path . -s res://game/tests/audio_test.gd` ověřuje varianty, výstupy, návaznost pozice, smyčky a vyvážení levého a pravého kanálu při otočení kamery o ±60°. Skutečné rozmístění kanálů se zkouší na vícekanálové sestavě.
Každé dno má svou skladbu: `music_reef`, `music_vents`, `music_garden`, `music_wreck`; k nim `music_menu` a `music_boss` pro vedoucího a závěr kampaně. Jsou v OGG, protože hrají celé dvě až tři minuty. Skladba dohraje do konce, začátek dalšího kola nastupuje až pod posledním dozníváním a je už v souboru; odkud pak pokračovat, říká `AGAIN` v `core/sfx.gd`. Autorovy předlohy jsou přepracované generativním nástrojem Googlu.

Zvuky úderů a nástrojů (seznam `RECORDED` v `source/build_audio.py`) jsou složené z nahrávek VSCO 2 Community Edition s licencí CC0; přes ně leží skutečné nahrávky z freesound.org, také CC0 (seznam v `assets/audio/zdroje.md`).

Hlasitost hudby vyrovnává `MUSIC_TRIM` podle měření obou verzí na přibližně −14,8 LUFS před herní hlasitostí. Zvlášť se upravují vrstvy prostředí přes `BED_DB`. Prostorové efekty počítají s překryvem nárazů a dopadajících modulů. Hlasitosti efektů srovnává tabulka `GAIN` v `core/sfx.gd`: nad hudbou leží velké výbuchy, pod nimi údery, nástroje, tlačítka a úplně dole kroky. Při silné ráně hudba na chvíli ustoupí. Po výměně zvuku je potřeba jeho řádek přeměřit.

Zvuky z hřiště mají místo: `Sfx.play(…, at)`, v boji `BattleView.sound()`, u hraček `Toy.sound()`. Posluchač (`Stage.ears`) stojí u bližšího kraje desky a otáčí se s kamerou. Na dvou reproduktorech je z toho levá a pravá strana, na domácím kině (3.1, 5.1, 7.1) i střed a záda, kde šumí moře. Rozhraní hraje zepředu. Hudba standardně také. Počet reproduktorů hlásí systém při startu hry (`Sfx.cinema()`).

Měřit se to dá bez domácího kina: `editor/movie_writer/speaker_mode` a `--write-movie`. Pozor, Godot 4.8 při více než dvou kanálech zapíše z každého bloku jen první část (u 5.1 třetinu) a zbytek nechá náhodný, takže se smí číst jen ta první. Skutečných ovladačů zvuku se to netýká.

Lak nese opotřebení (`used` v `shaders/borg.gdshaderinc`): přivařené záplaty, zatekliny, olej a základovku kolem oděrek. Znaků frakcí se nedotýká.

## Vedoucí
Pravidla ho berou jako humra s 10 životy, dvěma útoky a tím, že s ním nikdo nehne. Tělo má vlastní (`Borg.look()` vrací `giant`): japonský velekrab s rohy samurajské přilby, lampiony a neonem 深淵, propast, tedy Hlubina, a. s. Vlny na plátech jsou v `assets/textures/waves.png`, kreslí je `Coat.inked()`. Portrét se nepřevrací, znaky by byly zrcadlově.

## Testy
Nastavují `SEABORGS_TEST`, takže nesahají na uložené nastavení hráče. Spouštějí se z kořene projektu.
```bash
GAMES=40 FROM=0 godot --headless --path . -s res://game/tests/rules_test.gd       # pravidla a zápasy dvou počítačů, náhled = skutečnost
godot --headless --path . -s res://game/tests/compile.gd                          # načte všechny skripty
DIR=/tmp GAME=1 SEED=4 PACE=0.2 godot --path . -s res://game/tests/match_play.gd  # celý zápas v aplikaci, od menu po odvetu
godot --path . -s res://game/tests/sides_play.gd                                 # volba frakce: hřiště, panely i výsledek nosí tutéž; DIR=/tmp uloží obrázky
godot --path . -s res://game/tests/cards_play.gd                                 # každá hra z nabídky se opravdu otevře; pusť před vydáním
godot --headless --path . -s res://game/tests/crew.gd                             # výběr posádky a dna myší
GAMES=60 FROM=0 godot --headless --path . -s res://game/tests/balance.gd          # řádky ROW: kdo s čím vyhrává
PARTS=1 godot --path . -s res://game/tests/speed.gd                              # kolik ms stojí snímek a jednotlivé efekty
godot --path . -s res://game/tests/toys_test.gd                                  # drobnosti v útesu a sbírka nálezů, klikáním; po částech PART=floors, acts, rest a ONLY=can
OUT=/tmp godot --path . -s res://game/tests/look.gd                              # obrázky všech den, na porovnání vzhledu před a po
DIR=/tmp godot --path . -s res://game/tests/clicks.gd                             # skutečné kliknutí myší: krok, zpět, strk, výměna, urvání
PART=fight BRAND=2 DIR=/tmp godot --path . -s res://game/tests/pad_play.gd         # celá hra jen gamepadem, PART=pages, fight, exercise, first; BRAND=1 Xbox, 2 PlayStation
DIR=/tmp ONLY=crab,saw godot --path . -s res://game/tests/lookbook.gd              # korýši a moduly zblízka, NAKED=1 bez krunýře
ONLY=rules,duel,last3,last4,score,hill,levels GAMES=12 godot --headless --path . -s res://game/tests/modes_test.gd  # režimy a úrovně počítače
ONLY=rules,boss GAMES=12 godot --headless --path . -s res://game/tests/campaign_test.gd                 # pravidla kampaně, úspěšnost misí
PLAY=gate ROAD=0 DIR=/tmp godot --path . -s res://game/tests/campaign_play.gd     # celá kampaň v aplikaci, ROAD=1 druhá cesta a konec
godot --headless --path . -s res://game/tests/saved_test.gd                       # uložený zápas pokračuje přesně stejně jako nepřerušený, poškozený soubor se ignoruje
godot --headless --path . -s res://game/tests/start_test.gd                          # průkazy při startu a zvuky s místem na desce
DIR=/tmp godot --path . -s res://game/tests/saved_play.gd                         # odchod z rozehraného zápasu a mise a návrat přes menu
godot --headless --path . -s res://game/tests/link_test.gd                        # síť bez obrazu: kdo smí dovnitř, co se zahodí (chyby decode_variant jsou schválně)
game/tests/net_play.sh 4 2 3 /tmp                                                 # tři spuštěné hry spolu: karta, počet kamarádů, po kolika tazích poslední odejde
game/tests/net_back.sh /tmp                                                       # dvě spuštěné hry: výpadek, odchod a návrat, pád hostitele a znovuotevření
MODE=last SEATS=4 SEED=1 PACE=0.2 godot --path . -s res://game/tests/watch.gd     # počítače hrají na skutečné desce, MISSION=boss mise
```
`watch.gd` s `--headless --fixed-fps 30` odehraje zápas za 3 vteřiny, hodí se na hledání zaseknutí ve velkém. Víc oken přes sebe běží mnohem pomaleji než jedno.

`GAME` je pořadí karty 0 až 6 (první, druhá, volná hra, souboj, poslední krab, šrotovné, král hromady), `DRIVERS` obsazení míst (-2 prázdno, -1 člověk, 0 až 2 počítač); dno vybírá `BIOME` (`reef`, `vents`, `garden`, `wreck`). Do `DIR` se ukládají snímky obrazovky.

## Verze pro kamarády
```bash
game/source/build_release.sh
```
Vyrobí `dist/Clawsh-<verze>-mac.zip`, `-windows.zip` a `-linux.zip` (Linux x86-64) i s návodem (`source/release_readme.txt`), licencemi a souborem SHA-256. Všechny platformy sestaví ze stejného snímku projektu a automaticky aktualizuje odkazy a velikosti v obou jazykových verzích webu. Pro zkušební sestavení do jiné složky použij `RELEASE_DIR=/tmp/clawsh UPDATE_WEB=0 game/source/build_release.sh`. Potřebuje exportní šablony stejné verze Godotu. Číslo verze je v `project.godot` a v `export_presets.cfg`. Nastavení exportu vynechává testy, generátory a zbytky z Bug Bangu; co přibude do `exclude_filter`, to ve hře chybí bez varování. Obsah balíčku jde vyzkoušet testem: `godot --main-pack <pck nebo exe> -s $PWD/game/tests/match_play.gd` spuštěným z jiné složky a se `SEABORGS_TEST=1`. Bez dalšího je hra podepsaná jen ad hoc a Mac i Windows napoprvé varují. `NOTARY=clawsh game/source/build_release.sh` hru pro Mac navíc podepíše certifikátem Developer ID a nechá ji ověřit u Applu; `clawsh` je profil uložený příkazem `xcrun notarytool store-credentials`. Ikonu kreslí `source/build_app_icon.gd`.

## Vydání na Steamu
GodotSteam 4.24 a Steamworks SDK 1.65 jsou součástí projektu. Skript `game/source/build_steam.sh` vezme jeden snímek projektu, prověří potřebná aktiva a vyexportuje samostatné depoty pro Windows, macOS a Linux (Steam Deck). Steam build se spustí i bez AppID. Podrobnosti k [Steam Input, SteamPipe, podpisu macOS a nastavení Steam Cloud](steam/README.md).

## Teaser
```bash
PYTHON=<python s numpy a Pillow> game/source/teaser/build.sh
```
Natočí ve hře jednotlivé záběry a sestříhá z nich `dist/clawsh-teaser.mp4` a anglický `clawsh-teaser-en.mp4` (jen na Macu). Vedle každého leží menší `-web.mp4` pro stránku hry (`docs/teaser.mp4` a `docs/teaser-en.mp4`). Celý hraje na jednu skladbu, „Pod soubojem“ z `docs/web/hudba/fight.m4a`: střih běží na její doby, 120 za minutu, začátek bitky, šéf i logo padnou na její skutečné nástupy a pod Basovou bednou hraje sama, bez zvuků hry. Přehlídka den, korýšů a modulů má schválně klidnější tempo, ať si jich divák všimne. Záběry režíruje `source/teaser/shots.gd`: připraví dno a posádky a děj nechá na pravidlech. Pořadí, délky v dobách hudby a titulky jsou nahoře v `build.py`. S `FILM=<složka>` záběry zůstanou a jde znovu natočit jen některé (`build.sh tear boss`). Komiksové kresby jsou v teaseru vypnuté (`view.comics` v `shots.gd`), zblízka by zakrývaly děj. Obrázky a smyčky v `docs/web/` jsou ze záběrů teaseru, korýše s moduly pro dílnu na stránce (`docs/web/dilna/`) kreslí `source/web_art.gd`. Složka `docs/` je zároveň [stránka hry](https://yaneczech.github.io/ClawshOfTheSeaborgs/) na GitHub Pages; při novém vydání uprav v `docs/index.html` a `docs/en/index.html` odkazy ke stažení a velikosti (jsou tam dvakrát).

## Co tu není
Výprava, online zápas a počítačový soupeř z Bug Bangu jsou odstraněné, protože stály na broučích pravidlech; kampaň a soupeř jsou tu nové. Původní kód je v commitu `3cde1f3` a v Bug Bangu. Zbylé modely, textury, shadery a zvuky brouků v `assets/`, `shaders/` a `source/build_bugs.py` hra nepoužívá.
