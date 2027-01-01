# Technický popis

## Cvičiště
43 praktických úloh na jeden tah ve dvou stránkách pokrývá všech 30 útoků a Třesků, 16 modulů, 4 zásoby a nory. Poslední dvě úlohy patří langustině a do jejího odemčení se neukazují ani nepočítají (`Drills.many()`). `tests/drills_test.gd` ověřuje každou ukázku, dosažitelnost cíle, možnost chybného řešení i pokrytí všech schopností.

## Korýši, moduly a pole
Všechna čísla jsou v `core/defs.gd`. Síla označuje základní zranění před obranou, utržením modulu a dalšími účinky. Náhled v zápase ukazuje skutečný výsledek.

| Korýš | Životy | Útok | Začíná s |
|---|---|---|---|
| Krab | 5 | Strk: Rána silou 1 do souseda, i vlastního. Odstrčí o pole šikmo od sebe, stranu vybíráš. | Závaží |
| Kreveta | 5 | Prásk: Prvního korýše v řadě do 3 polí odfoukne o 2, i vlastního. Zraňuje jen případný náraz. | Baterie |
| Humr | 5 | Cvak: Rána silou 2 do souseda. Urve-li modul v klepetu, zraní nejvýš za 1. | Motorová pila |
| Poustevníček | 5 | Kutálka: Cíl až 4 pole v přímé řadě. Dovalí se po volném dně až o 3 pole a odstrčí o 1, i vlastního. Plechovka: první přímá zraňující rána od začátku jeho tahu do dalšího ubere o 1 méně. Náraz a vařící voda se nepočítají. | podle výběru |
| Strašek | 4 | Raz dva: Sousednímu soupeři dá dvě rány silou 1. Po vyřazení soupeřova korýše obnoví útoky a má alespoň 1 krok, není-li přilepený. | podle výběru |
| Houslista | 5 | Facka: Rána silou 1 do souseda, i vlastního. Posune ho o pole kolem sebe zvoleným směrem. | podle výběru |
| Rak | 5 | Kopanec: Rána silou 2 do souseda a odskok o pole dozadu. Bez možnosti odskočit má sílu 1. | podle výběru |
| Langusta | 6 | Výpad: Rána silou 2 přesně na 2 pole v řadě. Projde přes korýše, nabíječky a propast, skála ji zastaví. Výpad: dosáhne přesně na 2 pole; na souseda může použít modul nebo Třesk. | podle výběru |
| Stejnonožec | 7 | Lis: Rána do souseda silou 1, nebo 3, když má za sebou skálu, okraj či dalšího korýše nebo nabíječku. Těžká váha: má 2 základní kroky za tah. Baterie a zásoby mu je mohou přidat. | podle výběru |
| Langustina | 5 | Pinzeta: Rána silou 1 do souseda. Máš-li prázdné klepeto, vezme mu modul z klepeta a hned si ho nasadí. Pancíř krádeži zabrání. Odemkne se za celé Desatero. | podle výběru |

| Modul | Kam | Co dělá |
|---|---|---|
| Motorová pila | klepeto | Útok z klepeta. Rána silou 3 do souseda. Urve-li modul v klepetu, zraní nejvýš za 1. |
| Harpuna | klepeto | Útok z klepeta. První cíl v řadě do 3 polí zasáhne silou 1 a přitáhne k sobě, i vlastního. Překážka tah zastaví bez nárazu. |
| Kladivo | klepeto | Útok z klepeta. Rána silou 1 do souseda, i vlastního, a odhození o 2 pole rovně od sebe. |
| Odpalovací pružina | klepeto | Útok z klepeta. Sousedního korýše přehodí na pole hned za sebe, i zapřeného. Soupeři dá ránu silou 1, vlastnímu ne. |
| Hořák | klepeto | Útok z klepeta. Prvního soupeře v řadě do 2 polí zasáhne silou 2. Stojí-li hned vedle tebe, zasáhne silou 1 i korýše za ním, klidně vlastního. |
| Úhoř | klepeto | Útok z klepeta. Prvního soupeře v řadě do 2 polí zasáhne silou 1. Výboj zasáhne silou 1 i jeho sousedy, kromě střelce a vlastních nabíječek. |
| Minomet | klepeto | Útok z klepeta. Soupeře přesně na 3 pole zasáhne silou 2, v libovolném směru i přes překážky. |
| Magnet | klepeto | Útok z klepeta. Sebere soupeři zádový modul do 3 polí nebo volný modul do 4, jakýmkoli směrem. Nasadí ho do volného slotu, jinak přitáhne vedle sebe. |
| Bublinomet | klepeto | Útok z klepeta. Zavře prvního soupeře v řadě do 3 polí do bubliny a zruší zapření. Po odstrčení letí až k překážce nebo propasti; závaží ho brzdí. |
| Baterie | záda | Každá baterie přidá všem členům týmu 1 krok při začátku jejich tahu. |
| Závaží | záda | Omezuje nucené odhození i přitažení na nejvýš 1 pole, i v bublině. |
| Raketový zadeček | záda | Při pohybu přeletí skály, korýše i propasti. Přistát musí na volném dně. |
| Reaktivní pancíř | záda | Pohltí první přímou ránu nebo náraz jiného korýše do nositele. Útočníkovi zblízka vrátí ránu silou 1, při srážce přidá narazivšímu sílu 2. Pak zmizí. |
| Lodní vrtule | záda | Po posledním útoku může nositel utratit zbylé kroky, dokud vrtuli má. |
| Přísavka | klepeto | Útok z klepeta. Přisaje se na první skálu nebo korýše do 3 polí v řadě. Přitáhne tě až o 2 pole; soupeři dá ránu silou 1. Přilepený se nepohne. |
| Basová bedna | záda | Sousední spoluhráč má první přímou ránu do soupeře v každém běžném útoku o 1 silnější. Basy se nesčítají, sobě ani Třesku nepomáhají. |

**Třesk** (`Battle.fury`, zbraň `bang`) se plní tím, co tým ztratí: život nebo urvaný modul 1, pád do propasti 2. Plný je při 7 (`Defs.FURY`), v souboji a Posledním krabovi při 4. Smí ho použít jeden korýš místo útoku, ukazatel se tím vyprázdní a zapření proti němu neplatí. V první a druhé hře není.

| Korýš | Třesk | Co udělá |
|---|---|---|
| Krab | Buldozer | Rána silou 2 do sousedního soupeřova korýše. Hrne ho až o 4 pole a běží za ním po uvolněných polích. |
| Kreveta | Tsunami | Všechny soupeřovy korýše do 2 polí zasáhne silou 1 a odhodí o 2 pole od sebe. Nabíječky mine. |
| Humr | Mlýnek | Všechny sousední soupeře včetně nabíječek zasáhne silou 3. Korýše odhodí o pole od sebe. |
| Poustevníček | Stěhování | Vymění místo a nasazené moduly s jiným korýšem kdekoli na hřišti, kromě vedoucího. Nespotřebuje běžný útok, přilepený ho použít nemůže. |
| Strašek | Zvedák | Rána silou 4 do souseda a odhození o 3 pole rovně od sebe. |
| Houslista | Potlesk | Sousední korýše otočí kolem sebe o 2 pole zvoleným směrem, i vlastní. Soupeře i jejich nabíječky zasáhne silou 2. |
| Rak | Odtah | Rána silou 3 do sousedního soupeřova korýše a přehození přes vlastní záda až o 3 pole dozadu. |
| Langusta | Špíz | V přímé řadě na prvních 2 polích zasáhne každého soupeře silou 3. Vlastní mine, skála ho zastaví. |
| Stejnonožec | Objetí | V každém směru přitáhne prvního soupeře do 2 polí. Všechny, kdo pak stojí vedle něj, zasáhne silou 2. Nabíječku a vedoucího zasáhne jen zblízka. |
| Langustina | Podkop | Soupeře do 4 polí zasáhne zespodu silou 3, jakýmkoli směrem i pod překážkami. Odhodí ho o 2 pole a vyleze na jeho místě. Přilepená nekope a vedoucí je nedotknutelný. |

| Zásoba | Co udělá hned po šlápnutí |
|---|---|
| KPZ | vrátí až 2 životy; kdo je zdravý, nechá ji ležet |
| Energeťák | během vlastního tahu přidá 2 kroky, pokud korýš ještě neskončil a není přilepený |
| Lepidlo | v režimu se zapřením korýše zapře, pokud už není zapřený ani v bublině. Chodit a útočit může dál |
| Espresso | celý tým má o 2 body blíž k Třesku; v první a druhé hře, kde Třesk není, nepadá, a kdo už má plno, nechá ho ležet |

Zásoby (`Defs.SUPPLIES`) leží v `Battle.loose` jako moduly, ale nikdo je nenosí, magnet je nebere a do skladu kampaně nejdou. Kdo na nich stojí, dostane je na začátku svého tahu.

Skála zastaví a srazí modul ze zad, propast vyřadí, proud na konci kola odnese o 1 pole všechno, co v něm je. Sopouch na konci každého druhého kola odhodí sousedy o 2, celé to kolo předem bublá. Sasanka zastaví každého, zbylé kroky tím propadnou; kdo do ní byl vhozen, ten ve svém příštím tahu nikam nedojde, ani útokem (Kutálka jen na souseda, Buldozer hrne, ale neběží). Přilepený poustevníček se nesmí ani stěhovat. Co udělá moře na konci kola (proud, sopouchy i vařící voda), to se vyhodnotí najednou: kdo zmizí spolu, má remízu.

| Dno | Čím je jiné |
|---|---|
| Útes | proud a propasti, hraje se na něm i první a druhá hra |
| Sopouchy | čtyři sopouchy, málo propastí |
| Sasanky | osm sasanek, proud a propasti |
| Vrakoviště | hodně zdí z trosek a o dva moduly na zemi víc |
| Krabukičó (`mud`) | dvě propojené nory (tři pro tři hráče): kdo do jedné vleze nebo je do ní odhozen, vyleze druhou; stojí-li tam někdo, zůstane v první |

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

Krabukičó na 96 zápasech botů: začínající vyhrává 47 %, zápas trvá průměrně 5 kol.

Langustina na 960 zápasech botů: vyhrává 47,2 % (± 3,2), ostatní 49 až 54 %. V 400 soubojích 50,7 % (± 4,9). Je to odměna, ne výhoda: nemá být lepší než ostatní.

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

**Počítač** (`core/brain.gd`) má čtyři úrovně: pro děti (3), lehkou (0), střední (1) a těžkou (2). Čísla jsou v uložených hrách, pořadí pro hráče drží `Brain.LADDER`. Slušný hráč (střední počítač) porazí dětskou skoro vždy, lehkou asi v 9 zápasech z 10. V kampani mají děti od začátku i životy navíc. Přemýšlí ve vlastním vlákně a útok předem ukáže šipkou.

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
Na myš stačí všechno. Klávesy: `1` `2` útok, `3` Třesk, `Tab` další korýš, mezerník konec tahu (dokud může někdo ještě něco udělat, chce stisknout dvakrát), `Z` krok zpět, podržené `V` (na ovladači levá spoušť, když zrovna neradí) dosah všech soupeřů, kolečko nebo sevření dvou prstů přiblíží k místu pod kurzorem, pravé tlačítko s tažením nebo `W` `A` `S` `D` a šipky posunou desku, `Q` `E` a prostřední tlačítko ji otočí, `C` celé hřiště, `F11` nebo `Alt+Enter` celá obrazovka, `Esc` pauza. Dokud někdo může něco udělat, dotaz na konec tahu ho i jmenuje (`BattleView.still_able()`).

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
- Při lokální hře více lidí každý potvrdí vlastní krok přípravy. V něm si vybere frakci, barvu, případně posádku a ovládání. Ovládání se samo přepne na ovladač, na kterém hráč v přípravě něco zmáčkne (`CrewScreen.takes()`), dokud si ho nezvolí šipkami. Když je ovladačů méně než lidí a po automaticky zvoleném sáhne další hráč, koluje: oba mají Cokoliv je po ruce. Tahle volba v každém tahu přijme, co se ozve první. Přiřazený ovladač nebo klávesnice s myší patří jen jednomu hráči. V pauze na záložce Ovladač lze přiřazení změnit (také při odpojení zařízení). Nový tah vyžaduje uvolnění držených tlačítek a páček.
- Světlo týmu na DualShock 4 a DualSense (`Pad.desired_lights()`): přiřazený ovladač má zvolenou barvu hráče i během cizího tahu, sdílený ovladač přebírá barvu člověka na tahu. Funguje i v přípravě posádek a po síti. Přímé zařízení používá `Input.set_joy_light`, Steam Input používá fyzický handle a `setLEDColor`, včetně mapovatelného virtuálního Xbox ovladače. Na konci zápasu nebo při vypnutí volby se Steam vrátí k uživatelské barvě, přímý ovladač k neutrální modré (Godot neumí přečíst původní RGB). Během zápasu světlo i napovídá (`Pad.light_news()`): po zásahu na chvíli zčervená, s připraveným Třeskem pomalu pulzuje do bíla a s korýšem na posledním životě do tmy. V klidném obrazu a v pauze svítí jen barva týmu. Na záložce Ovladač je přepínač **Světlo týmu**.
- Vibrace (`Pad.feel()`): výběr, zásah, náraz, utržení, nacvaknutí, pád, Třesk. `BattleView.feel()` je pošle tomu, kdo útočí, i tomu, komu se něco stalo: zásah, odstrčení, proud, sopouch nebo ztráta korýše jsou cítit i v tahu soupeře. Co si mezi sebou udělají počítače, cítit není. Sílu, rychlost kamery, mrtvou zónu a směr přiblížení má záložka Ovladač, kde je i samostatné tlačítko Vyzkoušet vibrace. V hotseatu vlastní útok cítí ovladač hráče na tahu a zásah ovladač toho, komu korýš patří.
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

`core/online.gd` je druhá cesta ke stejnému `Link`: místnost na internetu přes Epic Online Services, kam se vchází kódem o devíti číslicích. Pravidla ani zprávy se neliší, `Link` jen dostane jiný drát (`Wire` pro TCP, `Online.Line` pro internet). Bez doplňku nebo bez klíčů hra internet nenabízí. Založení u Epicu, klíče, ověření a sestavení popisuje [online/README.md](online/README.md).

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

### Firewall Windows
Na obrazovce Hra po síti je tlačítko **Firewall Windows** před založením i během čekání na kamarády. Automatická volba vyžádá potvrzení UAC a přes systémový PowerShell nastaví dvě příchozí pravidla Windows Defender Firewallu: TCP `Link.PORT` (24816) a UDP `Link.CALL` (24817). Pravidla jsou omezená na aktuální spustitelný soubor, soukromý síťový profil a místní podsítě. Každá instalace má vlastní stabilní názvy pravidel, opakování je aktualizuje. Průvodce přečte výsledek administrátorského procesu a nabídne ruční postup, seznam povolených aplikací, pokročilá pravidla a kopírování cesty ke hře. Výslovný zákaz nebo spravovaná politika mohou mít přednost. Po aktualizaci MSIX může být potřeba povolit novou instalační cestu. Testy `tests/firewall_test.gd` vytvářejí příkazy bez spuštění privilegovaného procesu a `tests/firewall_play.gd` ověřují rozhraní.

### Různé verze v jedné hře

Spolu hrají jen hry se stejným `Link.PROTOCOL`. Číslo se zvedá, když se od posledního vydání změnila pravidla nebo zprávy, samotná verze hry se lišit může. Kdo má jiné, dovnitř se nedostane a obě strany se dozvědí, kdo má aktualizovat (`host_newer`, `host_older`, `friend_newer`, `friend_older` v `Words.NET`). V domácí síti je taková hra vidět v seznamu s poznámkou. Přes internet se hledá stejný název místnosti ve všech verzích, proto se `Online.seal()` nesmí měnit. Verze do 0.6 svoje číslo při odmítnutí neposílají, takže platí za starší. `link_test` hlídá otisk pravidel (`RULES`): po jejich změně spadne a připomene číslo.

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

### Desatero
Deset úkolů ve stránce Desatero (`ui/feats_screen.gd`), za každý se rozsvítí jedna noha a za všechny přijde langustina. Pravidla jsou v `core/feats.gd` a čtou jen události zápasu, takže `Battle` o nich neví a počítají se i po síti, každému na jeho počítači. Splněné se uloží hned, oznámení (`ui/feat_note.gd`) počká, až se deska uklidní. Rozehraný zápas si nese, co už se v něm stalo. Langustina se nabízí jen ve volné stavbě posádky a počítač ji sám nebere.

### Skiny korýšů
Připravený základ, zatím bez jediného skinu a bez obchodu (`core/skins.gd`). Nový skin je řádek v `Skins.list`: komu patří, co změní v materiálech (`look`), případně vlastní model se stejnými díly a značkami jako původní. Mění jen vzhled, `Battle.checksum()` ho nezná. Cestuje s posádkou (`{"kind", "module", "skin"}`), uložený zápas i kamarád po síti ho tedy uvidí. Lak a světla zůstávají v barvě týmu, aby bylo pořád poznat, čí kdo je. Kdo co smí nosit, rozhoduje jediné místo: `Skins.choice()`. Chybí výběr v sestavení posádky a naplnění `Skins.owned`; obojí přijde s prvním skinem.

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

V Nastavení a nápovědě na záložce Hra přepíná Zvukový výstup tři možnosti. Stereo přehrává nově zmasterované nahrávky. Sluchátka 3D používají předem zpracované soubory `phones_music_*.ogg` i širší prostorové vrstvy `phones_sea_*.ogg`. Domácí kino zachovává stereo master v předních kanálech a do vícekanálového výstupu přidává tiché, zpožděné a pásmově omezené odrazy. Na dvou kanálech přehraje stereo master. Samostatný diskrétní mix 5.1 ani 7.1 se neukládá. Změna výstupu zachová pozici skladby. Hlasitost prostředí teď řídí posuvník Zvuky.

Pro běžné hraní i export stačí soubory v repozitáři. Generování běží mimo Godot v Pythonu 3.12 s numpy, scipy, soundfile a imageio-ffmpeg. Spouští se z kořene projektu.

- `python game/source/sea_audio.py /cesta/ke/cc0` čte původní WAV a pět HQ náhledů pojmenovaných číslem nahrávky s příponou .mp3. Ověřené zdroje uvádí [seznam](assets/audio/zdroje.md). Každý typ korýše i vedoucí má čtyři varianty kroků. Nad původním mořem hraje podle skladby jedna ze šesti 72sekundových smyček a občasný detail v náhodném intervalu.
- `IEM_VST="/cesta/k/IEM" python game/source/master_music.py --jobs 3` načte původních sedm stereofonních MP4 v `dist/ukazky/hudba-clawsh/` a bonus `dist/ukazky/minimal/iron_tides.mp4`. Vyžaduje navíc `pedalboard`, `pyloudnorm`, dawdreamer 0.9.0 a VST2 pluginy [IEM 1.16.0](https://plugins.iem.at/download/). Zdroj dekóduje do plovoucích vzorků, jemně vyrovná spektrum a hlasitost na −14,8 LUFS, s čtyřnásobně převzorkovaným limiterem pouze u překračujících špiček. Z jednoho stereo masteru vytvoří 24bitové FLAC mastery, herní smyčky OGG Vorbis a webové M4A AAC 256 kb/s s obaly. Délka a bod smyčky zůstávají stejné. Prostorová varianta používá IEM StereoEncoder ±45°, tiché odrazy RoomEncoder a BinauralDecoder; společná ekvalizace zachovává barvu obou uší a basy pod 145 Hz. `python game/source/check_music.py` nezávisle změří LUFS, true peak, dynamiku, frekvenční pásma, obálku a mono součet. `python game/source/master_music.py --install-only` zkontroluje výsledky a zkopíruje ověřené herní a webové soubory. Mastery a měření jsou v `dist/hudba-master/`; bonusové OGG jsou připravené zvlášť. Žádné pluginy se nepřibalují.
- `IEM_VST="/cesta/k/IEM" python game/source/spatial_audio.py --sea` stejným IEM postupem zpracuje šest bezespárých vrstev moře s virtuálními zdroji ±80° a výraznějšími odrazy.
- `SOUNDS=/cesta/ke/cc0 ONLY=outboard,recoil python game/source/build_audio.py` obnoví tři nahrané varianty lodního šroubu a katapultu z HQ náhledů (249755, 94127, 667279) a místních CC0 vrstev; používá `afconvert` na macOS.
- `godot --headless --path . -s res://game/tests/audio_test.gd` ověřuje varianty, výstupy, návaznost pozice, smyčky a vyvážení levého a pravého kanálu při otočení kamery o ±60°. Skutečné rozmístění kanálů se zkouší na vícekanálové sestavě.
Kolem desky v Krabukičó stojí noční město (`view/town.gd`): čtyři čtvrti (`QUARTERS`), každá s jednou barvou neonu, a mezi nimi tmavá skála. Věže a bloky (`tower`, `spire`, `block`, `reactor`, `lair`, `sign*`, `diner` z `build_models.py`) stojí jen tam, kde z žádného natočení kamery nezakryjí desku (`hides()`). Dílna s mechanickým krabem má pevné místo za deskou mezi kartami, diváci mu ho nechají. Kabely (`ROADS`, `wire.gdshader`) spojují čtvrti: podle pozice ve skladbě jimi jednou za takt proběhne světlo a krab jednou za čtyři takty dvakrát cvakne klepetem. Při klidném obrazu nebo bez hudby se nic nehýbe. Materiály `Sign` a `Pane` dostanou barvu čtvrti v `Town.paint()`.

Každé dno má svou skladbu: `music_reef`, `music_vents`, `music_garden`, `music_wreck`, `music_mud` (Iron Tides of the Deep, šum moře má společný s vrakovištěm, `Sfx.WATER`); k nim `music_menu` a `music_boss` pro vedoucího a závěr kampaně. Jsou v OGG, protože hrají celé dvě až tři minuty. Skladba dohraje do konce, začátek dalšího kola nastupuje až pod posledním dozníváním a je už v souboru; odkud pak pokračovat, říká `AGAIN` v `core/sfx.gd`. Autorovy předlohy jsou přepracované generativním nástrojem Googlu.

Zvuky úderů a nástrojů (seznam `RECORDED` v `source/build_audio.py`) jsou složené z nahrávek VSCO 2 Community Edition s licencí CC0; přes ně leží skutečné nahrávky z freesound.org, také CC0 (seznam v `assets/audio/zdroje.md`).

Hlasitost hudby vyrovnává `MUSIC_TRIM` podle měření obou verzí na přibližně −14,8 LUFS před herní hlasitostí. Zvlášť se upravují vrstvy prostředí přes `BED_DB`. Prostorové efekty počítají s překryvem nárazů a dopadajících modulů. Hlasitosti efektů srovnává tabulka `GAIN` v `core/sfx.gd`: nad hudbou leží velké výbuchy, pod nimi údery, nástroje, tlačítka a úplně dole kroky. Při silné ráně hudba na chvíli ustoupí. Po výměně zvuku je potřeba jeho řádek přeměřit.

Zvuky z hřiště mají místo: `Sfx.play(…, at)`, v boji `BattleView.sound()`, u hraček `Toy.sound()`. Posluchač (`Stage.ears`) stojí u bližšího kraje desky a otáčí se s kamerou. Na dvou reproduktorech je z toho levá a pravá strana, na domácím kině (3.1, 5.1, 7.1) i střed a záda, kde šumí moře. Rozhraní hraje zepředu. Hudba standardně také. Počet reproduktorů hlásí systém při startu hry (`Sfx.cinema()`).

Měřit se to dá bez domácího kina: `editor/movie_writer/speaker_mode` a `--write-movie`. Pozor, Godot 4.8 při více než dvou kanálech zapíše z každého bloku jen první část (u 5.1 třetinu) a zbytek nechá náhodný, takže se smí číst jen ta první. Skutečných ovladačů zvuku se to netýká.

Lak nese opotřebení (`used` v `shaders/borg.gdshaderinc`): přivařené záplaty, zatekliny, olej a základovku kolem oděrek. Znaků frakcí se nedotýká.

## Vedoucí
Ing. Kanimiso, CSc., anglicky Dr. Kanimiso, PhD. *Kani miso* (蟹味噌) je japonská pochoutka přezdívaná krabí mozek, ve skutečnosti hlavně slinivka a játra. V kódu je to `giant`.

Pravidla ho berou jako humra s 10 životy, dvěma útoky a tím, že s ním nikdo nehne. Tělo má vlastní (`Borg.look()` vrací `giant`): japonský velekrab s rohy samurajské přilby, lampiony a neonem 深淵, propast, tedy Hlubina, a. s. Vlny na plátech jsou v `assets/textures/waves.png`, kreslí je `Coat.inked()`. Portrét se nepřevrací, znaky by byly zrcadlově.

Porážka vedoucího trvale zpřístupní Kanimisa pro zápasy sestavované po třech slotech (Volná hra, Šrotovné, Král hromady). Odměna je součástí profilu, takže přežije novou kampaň. V sestavě zabere dvě místa, má 10 životů, dva základní kroky a dva různé útoky za tah. Nosí jeden klepetní a jeden zádový modul. Má přirozený účinek Závaží, takže běžné nucené posunutí a přitažení je omezené na jedno pole. V Šrotovném je jeho první urvaný modul za 2 body, další za 1 a vyřazení za 4. Na hromadě se počítá za dva. Jeho vyřazení samo o sobě zápas neukončuje. Kampaňový boss má původní imunitu.

Dosah jednoho soupeře ukáže i kurzor na něm nebo na jeho kartě. Počítá ho `Battle.threat()` pro příští tah s tím, co má soupeř na sobě teď; `threats()` v `tests/rules_test.gd` ho porovnává se skutečnými cíli a `tests/threat_play.gd` zkouší ovládání.

Langustina má vlastní kód `IDDQD`, na ovladači ↓ ↓ ↑ ↑ → ← → ← zrušit potvrdit, a platí pro ni totéž co pro Kanimisa níž.

Skrytý cheat `IDKFA` nebo Konami Code na ovladači (↑ ↑ ↓ ↓ ← → ← → zrušit potvrdit) funguje jen v hlavním menu. Odemyká Kanimisa pro lokální zápasy do konce procesu, neukládá se do profilu a při síťovém výběru se neuplatní. Již rozehraný uložený zápas lze dohrát. Nová sestava po restartu opět vyžaduje odměnu nebo nové zadání cheatu.

Finální ověření proti běžným náhodným posádkám v párech stejných seedů s prohozením startující strany, přes všechna čtyři dna, střední AI: Volná hra 94/192 (49,0 %), Šrotovné 189/384 (49,2 %), Král hromady 180/384 (46,9 %). Na Sopouších je při Králi hromady silnější (60/96, 62,5 %), na Sasankách slabší (36/96, 37,5 %). Předchozí plně nepřemístitelná varianta vyhrávala přes 70 %. Testy: `tests/boss_test.gd`, `tests/boss_play.gd`, `tests/boss_balance.gd` a síťový `BOSS=1 tests/net_talk.sh`.


## Testy
Nastavují `SEABORGS_TEST`, takže nesahají na uložené nastavení hráče. Spouštějí se z kořene projektu.
```bash
GAMES=40 FROM=0 godot --headless --path . -s res://game/tests/rules_test.gd       # pravidla a zápasy dvou počítačů, náhled = skutečnost
godot --headless --path . -s res://game/tests/compile.gd                          # načte všechny skripty
DIR=/tmp GAME=1 SEED=4 PACE=0.2 godot --path . -s res://game/tests/match_play.gd  # celý zápas v aplikaci, od menu po odvetu
godot --path . -s res://game/tests/sides_play.gd                                 # volba frakce: hřiště, panely i výsledek nosí tutéž; DIR=/tmp uloží obrázky
godot --path . -s res://game/tests/cards_play.gd                                 # každá hra z nabídky se opravdu otevře; pusť před vydáním
godot --headless --path . -s res://game/tests/crew.gd                             # výběr posádky a dna myší
GAMES=60 FROM=0 godot --headless --path . -s res://game/tests/balance.gd          # řádky ROW: kdo s čím vyhrává (WITH=scampi ji dá pokaždé jedné straně, MODE=duel hraje souboj)
PARTS=1 godot --path . -s res://game/tests/speed.gd                              # kolik ms stojí snímek a jednotlivé efekty (CREW=scampi: všichni jsou ona)
godot --path . -s res://game/tests/toys_test.gd                                  # drobnosti v útesu a sbírka nálezů, klikáním; po částech PART=floors, acts, rest a ONLY=can
OUT=/tmp godot --path . -s res://game/tests/look.gd                              # obrázky všech den, na porovnání vzhledu před a po
DIR=/tmp godot --path . -s res://game/tests/clicks.gd                             # skutečné kliknutí myší: krok, zpět, strk, výměna, urvání
PART=fight BRAND=2 DIR=/tmp godot --path . -s res://game/tests/pad_play.gd         # celá hra jen gamepadem, PART=pages, fight, exercise, first; BRAND=1 Xbox, 2 PlayStation
DIR=/tmp ONLY=crab,saw godot --path . -s res://game/tests/lookbook.gd              # korýši a moduly zblízka, NAKED=1 bez krunýře
ONLY=rules,duel,last3,last4,score,hill,levels GAMES=12 godot --headless --path . -s res://game/tests/modes_test.gd  # režimy a úrovně počítače
ONLY=rules,boss GAMES=12 godot --headless --path . -s res://game/tests/campaign_test.gd                 # pravidla kampaně, úspěšnost misí
PLAY=gate ROAD=0 DIR=/tmp godot --path . -s res://game/tests/campaign_play.gd     # celá kampaň v aplikaci, ROAD=1 druhá cesta a konec
godot --headless --path . -s res://game/tests/saved_test.gd                       # uložený zápas pokračuje přesně stejně jako nepřerušený, poškozený soubor se ignoruje
godot --headless --path . -s res://game/tests/feats_test.gd                       # Desatero a skiny: co se počítá a co ne
DIR=/tmp godot --path . -s res://game/tests/holes_play.gd                         # Krabukičó v aplikaci: hudba, náhled, průchod a odhození
DIR=/tmp godot --path . -s res://game/tests/feats_play.gd                         # Desatero v aplikaci: splnění, oznámení, odemčení a langustina na hřišti
godot --headless --path . -s res://game/tests/start_test.gd                          # průkazy při startu a zvuky s místem na desce
DIR=/tmp godot --path . -s res://game/tests/saved_play.gd                         # odchod z rozehraného zápasu a mise a návrat přes menu
godot --headless --path . -s res://game/tests/online_test.gd                      # místnosti na internetu s náhradním Epicem, bez klíčů (sám pustí dva hosty)
godot --headless --path . -s res://game/tests/link_test.gd                        # síť bez obrazu: kdo smí dovnitř, co se zahodí (chyby decode_variant jsou schválně)
godot --headless --path . -s res://game/tests/same_quips_test.gd                 # hráči po síti slyší stejné hlášky, každý ve svém jazyce, i po návratu do zápasu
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
