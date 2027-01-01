class_name WordsCs
## The game in Czech, the language it was written in. English is in WordsEn; everybody reads Words.

const SIDES := ["vrakaři", "hlubináři", "medúzáři", "řasnáči"]      # the factions; their signs are Ui.MARKS
const NAMES := {"giant": "Kanimiso", "crab": "Krab", "shrimp": "Kreveta", "lobster": "Humr", "hermit": "Poustevníček", "boxer": "Strašek", "fiddler": "Houslista", "crayfish": "Rak", "isopod": "Stejnonožec", "spiny": "Langusta", "scampi": "Langustina", "charger": "Nabíječka",
	"saw": "Motorová pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "hammer": "Bourací kladivo", "torch": "Hořák", "eel": "Elektrický úhoř", "mortar": "Minomet", "catapult": "Odpalovací pružina", "plunger": "Přísavka", "rocket": "Raketový zadeček", "armor": "Reaktivní pancíř", "propeller": "Lodní vrtule", "speaker": "Basová bedna", "kit": "Krabička poslední záchrany", "brew": "Energeťák", "glue": "Vteřinové lepidlo", "espresso": "Espresso"}
const SHORT := {"saw": "Pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "hammer": "Kladivo", "torch": "Hořák", "eel": "Úhoř", "mortar": "Minomet", "catapult": "Pružina", "plunger": "Přísavka", "rocket": "Raketa", "armor": "Pancíř", "propeller": "Vrtule", "speaker": "Basy", "kit": "KPZ", "brew": "Energeťák", "glue": "Lepidlo", "espresso": "Espresso"}
const NICKS := {"crab": "Bagr", "shrimp": "Prásk", "lobster": "Kudla", "hermit": "Plechovka", "boxer": "Boxer", "fiddler": "Maestro", "crayfish": "Couvák", "isopod": "Mazel", "spiny": "Anténa", "scampi": "Krtek"}
const TRAITS := {"giant": "10 životů, 2 základní kroky a 2 různé útoky za tah. Má přirozený účinek Závaží. Zabírá 2 místa; v Králi hromady se počítá za dva. V Šrotovném je první urvaný modul za 2 body, vyřazení za 4.", "hermit": "Plechovka: první přímá zraňující rána od začátku jeho tahu do dalšího ubere o 1 méně. Náraz a vařící voda se nepočítají.", "isopod": "Těžká váha: má 2 základní kroky za tah. Baterie a zásoby mu je mohou přidat.", "spiny": "Výpad: dosáhne přesně na 2 pole; na souseda může použít modul nebo Třesk."}
const STATES := {"bubbled": "V bublině: je bez zapření a po odstrčení letí až k překážce nebo propasti; závaží ho brzdí. Bublina praskne i na konci jeho tahu.", "stuck": "Přilepený: do konce svého nejbližšího tahu se sám nepohne, útočit může."}
const BIOMES := {
	"reef": ["Útes", "Mořský proud a propasti."],
	"vents": ["Sopouchy", "Každé druhé kolo to bouchne. Nestůj vedle!"],
	"garden": ["Sasanky", "Koho do nich strčíš, ten se přilepí."],
	"wreck": ["Vrakoviště", "Hodně zdí a víc modulů na zemi."],
	"mud": ["Krabukičó", "Jednou norou tam, druhou ven."],
}
const CREW := {"lobby": "Kdo hraje a kde", "later": "Posádku staví Hráč %d", "floor": "Dno: %s", "floor_step": "Dno se vybírá v prvním kroku. Vrátíš se tam tlačítkem Zpět.", "giant_hint": "Kanimiso je v nabídce korýšů (2 místa).", "giant_cost": "2 místa", "giant_cheat": "IDKFA: Kanimiso odemčen", "scampi_cheat": "IDDQD: Langustina odemčena", "giant_temporary": "Do konce spuštěné hry, pouze lokálně.", "giant_unlocked": "Kanimiso odemčen! Ve volné hře zabere dvě místa v posádce.", "before": "Předtím %s", "title": "Postav posádku", "solo": "Vyber si krunýř", "hint": "{Šipkami|Pomocí [pad:lb] / [pad:rb]} vyměň korýše i modul. Kdo hraje, přepneš nahoře v panelu.", "side": "Frakce: znak a jméno, umí všechny totéž. Barvu si vybereš vedle.", "worn": "na sobě", "pocket": "v kapse", "empty": "Tohle místo je volné. Tlačítkem nahoře někoho posaď.", "fight": "Do boje", "shuffle": "Zamíchat", "back": "Zpět"}
const ATTACKS := {
	"shove": ["Strk", "Rána silou 1 do souseda, i vlastního. Odstrčí o pole šikmo od sebe, stranu vybíráš."],
	"blast": ["Prásk", "Prvního korýše v řadě do 3 polí odfoukne o 2, i vlastního. Zraňuje jen případný náraz."],
	"snip": ["Cvak", "Rána silou 2 do souseda. Urve-li modul v klepetu, zraní nejvýš za 1."],
	"saw": ["Pila", "Rána silou 3 do souseda. Urve-li modul v klepetu, zraní nejvýš za 1."],
	"harpoon": ["Harpuna", "První cíl v řadě do 3 polí zasáhne silou 1 a přitáhne k sobě, i vlastního. Překážka tah zastaví bez nárazu."],
	"roll": ["Kutálka", "Cíl až 4 pole v přímé řadě. Dovalí se po volném dně až o 3 pole a odstrčí o 1, i vlastního."],
	"punch": ["Raz dva", "Sousednímu soupeři dá dvě rány silou 1. Po vyřazení soupeřova korýše obnoví útoky a má alespoň 1 krok, není-li přilepený."],
	"slap": ["Facka", "Rána silou 1 do souseda, i vlastního. Posune ho o pole kolem sebe zvoleným směrem."],
	"kick": ["Kopanec", "Rána silou 2 do souseda a odskok o pole dozadu. Bez možnosti odskočit má sílu 1."],
	"press": ["Lis", "Rána do souseda silou 1, nebo 3, když má za sebou skálu, okraj či dalšího korýše nebo nabíječku."],
	"lunge": ["Výpad", "Rána silou 2 přesně na 2 pole v řadě. Projde přes korýše, nabíječky a propast, skála ji zastaví."],
	"magnet": ["Magnet", "Sebere soupeři zádový modul do 3 polí nebo volný modul do 4, jakýmkoli směrem. Nasadí ho do volného slotu, jinak přitáhne vedle sebe."],
	"bubble": ["Bublina", "Zavře prvního soupeře v řadě do 3 polí do bubliny a zruší zapření. Po odstrčení letí až k překážce nebo propasti; závaží ho brzdí."],
	"hammer": ["Kladivo", "Rána silou 1 do souseda, i vlastního, a odhození o 2 pole rovně od sebe."],
	"plunger": ["Přísavka", "Přisaje se na první skálu nebo korýše do 3 polí v řadě. Přitáhne tě až o 2 pole; soupeři dá ránu silou 1. Přilepený se nepohne."],
	"catapult": ["Katapult", "Sousedního korýše přehodí na pole hned za sebe, i zapřeného. Soupeři dá ránu silou 1, vlastnímu ne."],
	"torch": ["Hořák", "Prvního soupeře v řadě do 2 polí zasáhne silou 2. Stojí-li hned vedle tebe, zasáhne silou 1 i korýše za ním, klidně vlastního."],
	"eel": ["Výboj", "Prvního soupeře v řadě do 2 polí zasáhne silou 1. Výboj zasáhne silou 1 i jeho sousedy, kromě střelce a vlastních nabíječek."],
	"mortar": ["Mina", "Soupeře přesně na 3 pole zasáhne silou 2, v libovolném směru i přes překážky."],
	"plow": ["Buldozer", "Rána silou 2 do sousedního soupeřova korýše. Hrne ho až o 4 pole a běží za ním po uvolněných polích."],
	"boom": ["Tsunami", "Všechny soupeřovy korýše do 2 polí zasáhne silou 1 a odhodí o 2 pole od sebe. Nabíječky mine."],
	"whirl": ["Mlýnek", "Všechny sousední soupeře včetně nabíječek zasáhne silou 3. Korýše odhodí o pole od sebe."],
	"trade": ["Stěhování", "Vymění místo a nasazené moduly s jiným korýšem kdekoli na hřišti, kromě vedoucího. Nespotřebuje běžný útok, přilepený ho použít nemůže."],
	"uppercut": ["Zvedák", "Rána silou 4 do souseda a odhození o 3 pole rovně od sebe."],
	"clap": ["Potlesk", "Sousední korýše otočí kolem sebe o 2 pole zvoleným směrem, i vlastní. Soupeře i jejich nabíječky zasáhne silou 2."],
	"tow": ["Odtah", "Rána silou 3 do sousedního soupeřova korýše a přehození přes vlastní záda až o 3 pole dozadu."],
	"hug": ["Objetí", "V každém směru přitáhne prvního soupeře do 2 polí. Všechny, kdo pak stojí vedle něj, zasáhne silou 2. Nabíječku a vedoucího zasáhne jen zblízka."],
	"skewer": ["Špíz", "V přímé řadě na prvních 2 polích zasáhne každého soupeře silou 3. Vlastní mine, skála ho zastaví."],
	"pinch": ["Pinzeta", "Rána silou 1 do souseda. Máš-li prázdné klepeto, vezme mu modul z klepeta a hned si ho nasadí. Pancíř krádeži zabrání."],
	"burrow": ["Podkop", "Soupeře do 4 polí zasáhne zespodu silou 3, jakýmkoli směrem i pod překážkami. Odhodí ho o 2 pole a vyleze na jeho místě. Přilepená nekope."],
}
## When it is worth using.
const TIPS := {
	"shove": "Hledej skálu nebo propast šikmo za soupeřem.",
	"blast": "Když je soupeř 1 až 2 pole před propastí nebo skálou.",
	"snip": "Na toho, kdo má v klepetu nejhorší zbraň.",
	"saw": "Na zraněné a na nabíječky.",
	"harpoon": "Přes propast. Nebo si přitáhni oběť ke kamarádovi.",
	"hammer": "Když je propast nebo skála rovně za soupeřem.",
	"plunger": "Přes propast, za soupeřem i pryč od něj. Skála stačí.",
	"catapult": "Když máš propast za zády ty. A na každého, kdo se zapřel.",
	"torch": "Když stojí dva soupeři za sebou.",
	"eel": "Do hloučku. Miř na toho, kdo má nejvíc sousedů.",
	"mortar": "Na toho, kdo se schovává za skálou.",
	"roll": "Když jsi daleko a za soupeřem je propast.",
	"punch": "Dorážej zraněné. Za každého máš další útok.",
	"slap": "Stoupni si tak, aby skála nebo propast byla vedle vás obou.",
	"kick": "Nech si za zády volno. Odskokem i sebereš, co tam leží.",
	"press": "Ke skále. Jako zeď poslouží i tvůj kamarád.",
	"lunge": "Zpoza kamaráda nebo přes propast. K soupeři se nelep.",
	"magnet": "Napřed seber pancíř nebo závaží, pak ať udeří kamarád.",
	"bubble": "Na zapřeného. Pak do něj strč kamarádem.",
	"plow": "Když máš za soupeřem dlouhou volnou cestu k propasti.",
	"boom": "Doprostřed hloučku, nejlíp u propasti.",
	"whirl": "Když máš kolem sebe aspoň dva.",
	"trade": "Vem si nejlepší výbavu na hřišti a hned s ní udeř.",
	"uppercut": "Na nejsilnějšího nebo na nabíječku.",
	"clap": "Doprostřed davu, nejlíp kousek od propasti.",
	"tow": "Propast nech za sebou, ne před sebou.",
	"hug": "Když je propast mezi vámi, spadne do ní cestou.",
	"skewer": "Když stojí dva soupeři těsně za sebou.",
	"pinch": "S prázdným klepetem na toho, kdo má nejlepší výbavu.",
	"burrow": "Na toho, kdo se schovává vzadu, nejlíp před propastí.",
}
const TIP := "Kdy"
## The training ground: name, what to do, and what it is good for.
const DRILLS := {
	"snip": ["Urvi a nacvakni", "Humr cvakne krabovi kladivo. Pak pro něj dojdi svým krabem.", "Urvané klepeto tlumí ránu na nejvýš 1 život. Kdo o něj přijde, ztratí druhý útok. Modul padá za něj."],
	"shove": ["Do skály", "Natlač humra do skály, ať mu odletí baterie. Krab strká šikmo a stranu vybíráš {myší|pomocí [pad:move]}.", "Náraz bere modul ze zad a ještě ubere život. Napřed najdi skálu, pak teprve místo, odkud strčit."],
	"blast": ["Do propasti", "Krab má plno životů. Jednou ranou je po něm: odfoukni ho do propasti.", "Propast nekouká na životy. Kreveta fouká rovně o 2 pole, takže si stoupni přesně naproti."],
	"roll": ["Rak & Roll", "Dokutálej se s poustevníčkem do krevety a shoď ji.", "Kutálka tě doveze a ještě strčí o 1. Cesta musí být rovná a volná."],
	"punch": ["Dva za jeden tah", "Strašek má vyřadit oba dva. Koho vyřadí, po tom smí o krok dál a znovu.", "Bez obranných účinků dorazí soupeře se 2 životy dvěma ranami. Vyřazení mu obnoví útoky."],
	"slap": ["Dokola", "Pošli kraba do propasti. Houslista ho posune kolem sebe a stranu vybíráš {myší|pomocí [pad:move]}.", "Facka neodhazuje, točí. Hledej místo, odkud je propast vedle tebe i vedle oběti."],
	"kick": ["Na zpátečku", "Vyřaď kraba. Rak kopne za 2, jen když má za zády volné pole.", "Rak po kopanci odskočí. Se skálou za zády kope jen napůl."],
	"press": ["Do lisu", "Vyřaď humra jednou ranou. Lis drtí za 3, jen když má humr za sebou skálu.", "Zeď nemusí být skála. Stačí okraj hřiště nebo kdokoliv, i tvůj kamarád."],
	"lunge": ["Držet odstup", "Vyřaď straška. Langusta bodá přesně na 2 pole, tak si nestoupej hned k němu.", "Výpad letí i přes propast a přes kohokoliv. Zastaví ho jen skála."],
	"harpoon": ["Přes propast", "Stoupni si naproti straškovi, ať je propast mezi vámi. A zatáhni.", "Harpuna přitahuje. Skála nebo jiný korýš v cestě zastaví tah bez nárazu. Přes propast může oběť spadnout."],
	"hammer": ["Rovně a daleko", "Propast je dvě pole za poustevníčkem. Najdi místo, odkud ho tam kladivo pošle.", "Kladivo odpálí o 2 rovně od tebe. Strk by na to nestačil."],
	"torch": ["Dva za sebou", "Spal oba jedním plamenem.", "Plamen projde i prvním. Musíš stát hned vedle něj a druhý musí být přesně za ním."],
	"eel": ["Do hloučku", "Zasáhni výbojem všechny tři.", "Výboj skočí na všechny vedle zasaženého. Miř na prostředního a svoje drž dál."],
	"mortar": ["Přes skálu", "Kreveta se schovala za skálu. Jsi moc blízko, poodstup.", "Minomet střílí přesně na 3 pole, i mimo řadu. Dva kroky od soupeře je k ničemu."],
	"plunger": ["Instalatér letí", "Straškovi zbývá 1 život a mezi vámi je propast. Stoupni si do řady a přisaj se na něj.", "Harpuna tahá soupeře k tobě, přísavka tebe k němu. Přes propast přeletíš, pokud je před cílem volné dno, na kterém můžeš skončit."],
	"catapult": ["Přes hlavu", "Krab se zapřel. Stoupni si mezi něj a propast a hoď ho za sebe.", "Pružina hází dozadu a zapření proti ní nepomůže. Propast měj za zády ty, ne soupeř."],
	"propeller": ["Uřízni a ujeď", "Cvakni krabovi pilu a dojeď si pro ni. S vrtulí ti kroky po útoku zůstanou.", "Napřed udeř, pak teprve choď. Každý krok před útokem ti bude chybět po něm."],
	"crash": ["Dva do sebe", "Naraz straška do kraba. Oba přijdou o záda.", "Srážka bolí oba. Dva soupeři vedle sebe jsou stejně dobří jako skála."],
	"speaker": ["Pořádně nahlas", "Krab má 3 životy a humr dává za 2. Přiveď k němu krevetu s basy a pak cvakni.", "Basy zesílí první ránu každého, kdo stojí vedle. Napřed ať dojde bedna, pak teprve bij."],
	"magnet": ["Svlékni ho", "Pancíř pohltí první ránu. Seber ho magnetem, pak ať udeří humr pilou.", "Pořadí rozhoduje: napřed ten, kdo svléká, pak ten, kdo bije."],
	"bubble": ["Zapřený krab", "Krab se zapřel a nejde odstrčit. Zavři ho do bubliny a pak do něj foukni.", "Bublina zruší zapření a oběť letí, dokud do něčeho nenarazí. Nebo nespadne."],
	"friend": ["Hoď kamaráda", "Na straška je humr daleko. Vyber krevetu, {zmáčkni Prásk|stiskni [pad:x] (Prásk)} a foukni do humra.", "Samotný Prásk kamaráda nezraní. Pozor na náraz nebo sasanku. Na svoje musíš útok napřed zvolit {tlačítkem útoku|tlačítkem [pad:x] nebo [pad:y]}."],
	"bang": ["Třesk", "Všichni tři jsou zapření. Doběhni mezi ně, {zmáčkni Tsunami a klikni na sebe|stiskni [pad:rt] (Tsunami) a potvrď [pad:a]}.", "Proti Třesku se nikdo nezapře. Šetři si ho na chvíli, kdy trefí víc soupeřů."],
	"bang_plow": ["Buldozer", "Rozjeď kraba proti humrovi a pomocí Třesku ho shrň do propasti.", "Buldozer hrne soupeře a krab běží po uvolněných polích."],
	"bang_whirl": ["Mlýnek", "Humr má oba soupeře vedle sebe. Vyřaď je jedním Třeskem.", "Mlýnek zasáhne všechny sousední soupeře silou 3."],
	"bang_trade": ["Převlékárna", "Vyměň si poustevníčkem místo s humrem, vezmi pilu a vyřaď kraba.", "Stěhování přesune i nasazené moduly a běžný útok zůstane."],
	"bang_uppercut": ["Zvedák", "Straškem odhoď humra do propasti pomocí Zvedáku.", "Zvedák zasáhne silou 4 a odhodí soupeře až o 3 pole."],
	"bang_clap": ["Potlesk", "Houslistou otoč sousedy tak, aby jeden spadl do propasti. Použij Třesk a zvol stranu.", "Potlesk otočí okolní korýše až o dvě pole."],
	"bang_tow": ["Odtah", "Rak má propast za zády. Přehoď do ní humra Třeskem.", "Odtah přehodí soupeře přes raka na druhou stranu."],
	"bang_hug": ["Objetí", "Stejnonožec má soupeře ve dvou směrech. Přitáhni a vyřaď oba Třeskem.", "Objetí nejprve přitahuje, potom udeří sousedy."],
	"bang_skewer": ["Špíz", "Langusta má dva soupeře za sebou. Zasáhni oba jediným Špízem.", "Špíz zasáhne soupeře na prvních dvou polích v přímé řadě."],
	"saw": ["Síla pily", "Krab bez klepetního modulu má 3 životy. Vyřaď ho pilou jedinou ranou.", "Pila má sílu 3, při utržení modulu ale zraní nejvýš za 1."],
	"battery": ["Energie pro tým", "Krab je daleko od humra s jedním životem. Využij společný čtvrtý krok a udeř.", "Baterie přidává krok všem členům týmu na začátku tahu."],
	"weight": ["Zbav ho závaží", "Krab má závaží. Napřed mu ho seber magnetem a pak ho krevetou odfoukni do propasti.", "Závaží omezuje odhození i přitažení na jedno pole."],
	"rocket": ["Přelet překážky", "Přelet s raketou přes skálu a propast na volné pole, pak cvakni straška.", "Raketu můžeš použít k běžnému pohybu, přistát musíš na volném dně."],
	"armor": ["Prolom pancíř", "Humr má pancíř a 1 život. Strašek ho vyřadí dvojitým úderem.", "První ránu pancíř pohltí a zblízka vrátí 1. Druhá projde."],
	"kit": ["První pomoc", "Krab je zraněný. Dojdi pro KPZ na označené pole.", "KPZ vrátí až 2 životy a zdravý korýš ji nechá ležet."],
	"brew": ["Extra kroky", "Seber energeťák na cestě a dojdi k vzdálenému straškovi. Vyřaď ho Cvaknutím.", "Energeťák okamžitě přidá 2 kroky, pokud ještě můžeš chodit."],
	"glue": ["Zapření při pohybu", "Dojdi na lepidlo hned vedle kraba a pak ho Cvaknutím vyřaď.", "Lepidlo tě hned zapře. Můžeš dál chodit i útočit."],
	"espresso": ["Dobij Třesk", "Týmu chybí dva body Třesku. Dojdi pro espresso a vyřaď oba soupeře Mlýnkem.", "Espresso přidá až 2 body společného ukazatele Třesku."],
	"hole": ["Zkratka", "Krab se schoval za skály a pěšky k němu nedojdeš. Vlez do nory a po výstupu ho cvakni.", "Nory jsou propojené: do jedné vlezeš, z druhé vylezeš a nestojí to ani krok navíc. Soupeře do nich můžeš i odhodit."],
	"pinch": ["Půjčím si to", "Krab má pilu a langustina prázdné klepeto. Vezmi mu ji Pinzetou.", "Ukradený modul si langustina hned nasadí. Musí ale mít prázdné klepeto a oběť nesmí mít pancíř."],
	"bang_burrow": ["Podkop", "Mezi vámi jsou skály. Podhrab se pod nimi, vyraz kraba do propasti a vylez na jeho místě.", "Podkop míří do 4 polí i mimo řadu. Soupeř letí směrem od tebe, takže si napřed vyber, odkud začneš kopat."],
}
const DRILL := {"page": "Strana %d/%d", "previous": "Předchozí", "next_page": "Další strana", "goal_missing": "Zkus použít správnou schopnost nebo sebrat potřebnou zásobu.","title": "Cvičiště", "menu": "Cvičiště", "rows": ["Vlastní útoky", "Moduly", "Dohromady", "Třesky", "Výbava", "Zásoby a dno"], "status": "Cvičení %d z %d", "count": "%d z %d", "back": "Zpět", "start": "Začít %d. cvičení", "here": "Začni tady", "on": "Pokračuj tady", "again": "Projít znovu",
	"show": "Ukaž mi to", "watch": "Dívej se", "yours": "A teď ty", "retry": "Znovu", "won": "Povedlo se!", "missed": "Tudy ne", "missed_about": "Dej Znovu. Nebo si to nech ukázat.", "onto": "Do kampaně", "more": "Další cvičení", "step": "Krok %d z %d", "pause": "Krokovat", "go": "Další krok", "walks": "%s jde na označené pole.", "hits": "%s použije %s.",
	"why": {"far": "%s už nemá kroky a na nikoho nedosáhne. Napřed se přibliž, pak teprve útoč.", "fall_none": "Nikdo do propasti nespadl. Stoupni si tak, aby byla přesně ve směru rány.", "fall_held": "Soupeř se zapřel a nikdo ho neposune. Napřed zruš zapření.", "fall_some": "Do propasti spadl jen %d z %d. Najdi místo, odkud je zasáhneš všechny.",
		"out": "Vyřazeno %d z %d. Zkus jiné místo nebo jiné pořadí.", "claw": "Klepeto mu zůstalo. Urve ho jen rána za 2 a víc.", "wear": "Klepeto je dole, ale nikdo si pro něj nedošel. Šlápni na něj tím, kdo má prázdno.", "back": "Modul na zádech zůstal. Soupeř musí do něčeho narazit.", "back_some": "O záda přišel jen %d z %d. Naraz jednoho do druhého."}, "next": "Další", "all": "Přehled"}
const BANG := {"name": "Třesk", "about": "Tým získá 1 bod za ztracený život či urvaný modul, 2 za pád do propasti. Plný Třesk vyprázdní ukazatel a zruší zapření zasažených.", "ready": "Nabito!"}
const MODULES := {
	"saw": "Útok z klepeta. " + ATTACKS.saw[1],
	"harpoon": "Útok z klepeta. " + ATTACKS.harpoon[1],
	"battery": "Každá baterie přidá všem členům týmu 1 krok při začátku jejich tahu.",
	"weight": "Omezuje nucené odhození i přitažení na nejvýš 1 pole, i v bublině.",
	"magnet": "Útok z klepeta. " + ATTACKS.magnet[1],
	"bubble": "Útok z klepeta. " + ATTACKS.bubble[1],
	"hammer": "Útok z klepeta. " + ATTACKS.hammer[1],
	"torch": "Útok z klepeta. " + ATTACKS.torch[1],
	"eel": "Útok z klepeta. " + ATTACKS.eel[1],
	"mortar": "Útok z klepeta. " + ATTACKS.mortar[1],
	"plunger": "Útok z klepeta. " + ATTACKS.plunger[1],
	"catapult": "Útok z klepeta. " + ATTACKS.catapult[1],
	"rocket": "Při pohybu přeletí skály, korýše i propasti. Přistát musí na volném dně.",
	"armor": "Pohltí první přímou ránu nebo náraz jiného korýše do nositele. Útočníkovi zblízka vrátí ránu silou 1, při srážce přidá narazivšímu sílu 2. Pak zmizí.",
	"propeller": "Po posledním útoku může nositel utratit zbylé kroky, dokud vrtuli má.",
	"speaker": "Sousední spoluhráč má první přímou ránu do soupeře v každém běžném útoku o 1 silnější. Basy se nesčítají, sobě ani Třesku nepomáhají.",
	"kit": "Zraněnému po sebrání vrátí až 2 životy. Zdravý ji nechá ležet.",
	"brew": "Během vlastního tahu přidá 2 kroky, pokud korýš ještě neskončil a není přilepený.",
	"glue": "V režimu se zapřením korýše hned zapře, pokud už není zapřený ani v bublině. Chodit a útočit může, zapření končí na začátku jeho dalšího tahu nebo při jeho zrušení.",
	"espresso": "Přidá týmu až 2 body Třesku. Při vypnutém nebo plném Třesku zůstane ležet.",
}
const NO_CLAW := ["Prázdno", "Sem se nacvakne zbraň do klepeta."]
const CHARGER := "Kdo přijde o obě, prohrál."
const GROUND := {
	"rock": ["Skála", "Náraz do skály zastaví pohyb, dá ránu silou 1 a může urvat modul ze zad."],
	"abyss": ["Propast", "Kdo do ní spadne, je pryč."],
	"flow": ["Proud", "Na konci kola nese korýše a volné moduly o 1 pole. Překážky je zastaví; zapření, vedoucí a protiskluzové nohy proud ustojí."],
	"vent": ["Sopouch", "Na konci každého sudého kola odhodí sousední korýše o 2 pole. Zapření, vedoucí a protiskluzové nohy odolají."],
	"anemone": ["Sasanka", "Zastaví pohyb. Kdo je do ní nuceně posunut, nepohne se do konce svého příštího tahu, pokud nemá protiskluzové nohy."],
	"hole": ["Nora", "Nory jsou propojené. Kdo do jedné vleze nebo je do ní odhozen, vyleze druhou. Stojí-li tam někdo, zůstane v první."],
	"crate": ["Bedna", "Příští kolo spadne sem."],
	"boil": ["Vařící voda", "Kdo tu zůstane na konci kola, přijde o 2 životy."],
	"soon": ["Voda se ohřívá", "Příští kolo to tu začne vřít."],
	"hill": ["Hromada", "Kdo tu má na konci kola víc korýšů, dostane bod."],
	"exit": ["Přepážka", "Sem se musíš dostat."],
}

const MOTTO := "Urvi soupeři klepeto a pusť se s ním do něj."
const MENU := {"campaign": "Kampaň", "campaign_sub": "Reklamace na dně moře", "campaign_on": "Pokračovat: %s", "play": "Zápas", "play_sub": "proti kamarádům i počítači", "resume": "Pokračovat", "play_on": "%s · %d. kolo", "learn": "Naučit se hrát · 1. cvičení", "anew": "Nový zápas", "net": "Hra po síti", "help": "Nastavení a nápověda", "quit": "Ukončit", "lift": "Na zvedáku", "fresh": "Verze %s je venku", "fresh_sub": "Stáhnout z GitHubu"}
const PICK := {"crowd": "Soupeře si vybereš dál", "versus": ["Dva hráči u jednoho počítače", "Ty proti počítači · lehký", "Ty proti počítači · střední", "Ty proti počítači · těžký", "Ty proti počítači · pro děti"], "title": "Kterou hru?", "back": "Zpět", "tip": "Začni tady", "tip_next": "Teď tuhle", "against": "Druhý hráč", "side": "Hraješ za", "learn": "Základ", "wild": "Na divoko",
	"facts": ["3 na 3", "3 na 3", "3 na 3", "1 na 1", "2 až 4 hráči", "do 7 bodů", "do 4 bodů"]}
## Who holds the claws; index is the level of the computer + 2.
const DRIVERS := ["nikdo", "člověk", "počítač: lehký", "počítač: střední", "počítač: těžký", "počítač: pro děti"]
const NET := {"floor": "Dno vybírá hostitel.", "far": "Přes internet", "near": "V domácí síti", "far_about": "Přes internet: hra ti dá kód místnosti a ty ho pošleš ostatním. Nikdo nepotřebuje účet ani VPN, spojení zařídí služba Epic Online Services. V domácí síti si hra vystačí sama.", "by_code": "Není tu? Opiš kód nebo adresu od toho, kdo hru založil:", "code": "Kód místnosti", "code_about": "Pošli ho ostatním. {Kliknutím|Tlačítkem [pad:a]} se zkopíruje.", "code_note": "Kdo má kód, může dovnitř, dokud nezačne zápas. Všichni potřebují stejnou verzi hry.", "opening": "Otevírám místnost…", "calling_far": "Hledám místnost a spojuju vás přes internet. Může to trvat i půl minuty.", "room_again": "Místnost teď není v seznamu, zkouším ji vrátit. Kdo je uvnitř, hraje dál.", "code_bad": "Tohle není kód ani adresa. Kód má devět číslic, třeba 123-456-789.", "no_room": "Místnost s tímhle kódem není otevřená. Zkontroluj číslice.", "room_silent": "Místnost jsem našel, ale spojení se nepovedlo. Zkontroluj internet a čas v počítači.", "net_off": "Na internet se nejde dostat. Zkontroluj připojení.", "epic": "Služba Epicu teď neodpovídá. Zkus to za chvíli, nebo hraj v domácí síti.", "same_computer": "Tuhle místnost založil tenhle počítač. Připojit se musí jiný.",
	"firewall_advanced": "Pokročilá pravidla", "firewall_advanced_opened": "Otevřena pokročilá pravidla firewallu.", "firewall_blocked": "Výslovný zákaz může mít přednost před povolením. V pokročilých pravidlech zkontroluj příchozí pravidla pro tento soubor hry.", "firewall_title": "Firewall Windows", "firewall_back": "Zpět", "firewall_grant": "Povolit LAN", "firewall_auto": "Automatické povolení", "firewall_auto_about": "Na počítači, který hru zakládá, vytvoří dvě pravidla jen pro tento soubor hry. Windows zobrazí žádost správce; potvrď ji pouze na své důvěryhodné síti.", "firewall_ports": "TCP %d · UDP %d", "firewall_private": "Příchozí spojení se povolí pro tento program na soukromém profilu sítě a z místních podsítí.", "firewall_retry": "Potom zkus připojení znovu. Pokud Windows řadí domácí síť mezi veřejné, zkontroluj její profil v nastavení sítě. Spravované počítače mohou vyžadovat správce.", "firewall_manual": "Ruční postup", "firewall_steps": ["1. Otevři povolené aplikace ve firewallu.", "2. Zvol Změnit nastavení a Povolit jinou aplikaci.", "3. Vyber soubor hry podle cesty níže a zaškrtni pouze Soukromé."], "firewall_path": "Cesta ke spuštěné hře", "firewall_manual_open": "Otevřít povolené aplikace", "firewall_copy": "Kopírovat cestu ke hře", "firewall_manual_opened": "Otevřeno v systému. Pokračuj podle ručního postupu.", "firewall_manual_failed": "Nastavení se nepodařilo otevřít. Najdeš je v Zabezpečení Windows.", "firewall_copied": "Cesta je zkopírovaná.", "firewall_working": "Čekám na potvrzení Windows a dokončení nastavení…", "firewall_success": "Pravidla vytvořena. Vrať se a zkus připojení.", "firewall_cancelled": "Potvrzení bylo zrušeno. Můžeš zkusit znovu nebo použít ruční postup.", "firewall_failed": "Pravidla se nepodařilo dokončit. Zkontroluj oprávnění nebo použij ruční postup.", "firewall_unavailable": "Automatický postup v tomto prostředí není dostupný. Použij ruční postup.",
	"langusta": "LANgusta připojena. Teď je to podle mého gusta!", "title": "Hra po síti", "host_title": "Založit hru", "host_about": "Ostatní se připojí k tobě. Hru, dno a kola vybíráš ty.", "host": "Založit",
	"join_title": "Připojit se", "join_about": "Hra v okolí se tu ukáže sama.", "by_hand": "Není tu? Opiš adresu od toho, kdo hru založil:", "join": "Připojit",
	"vpn": "Jste každý jinde? Zapněte si všichni stejnou VPN, třeba Hamachi, ZeroTier nebo Tailscale. Hra ji pak bere jako domácí síť.",
	"looking": "Hledám hry v okolí…", "around": "Hry v okolí, stačí {kliknout|vybrat}:",
	"address": "Tvoje adresa", "address_about": "Pošli ji ostatním. {Kliknutím|Tlačítkem [pad:a]} se zkopíruje.", "copied": "Zkopírováno, pošli ji dál.", "offline": "Tenhle počítač není v žádné síti.",
	"crowd": "Kdo je tady", "you": "Ty", "friend": "Kamarád %d", "boss": "Hostitel", "hint": "{Šipkami|Pomocí [pad:lb] / [pad:rb]} vyměň svoje korýše i moduly. O ostatní se starají ostatní.", "free": "volné místo", "pick": "Vybrat hru",
	"calling": "Volám…", "calling_about": "Když to trvá dlouho, zkontroluj adresu a jestli hru nestopnul firewall.",
	"inside": "Jsi uvnitř", "inside_about": "Čeká se, až hostitel vybere hru.",
	"nobody": "Na téhle adrese nikdo neodpovídá.", "wall": "Hru vidím, ale dovnitř mě nepustí. Nejspíš ji blokuje firewall na druhém počítači. Povol ji tam, nebo hru založ tady.",
	"wall_about": "Když se systém zeptá na firewall, povol hru pro důvěryhodnou místní síť.",
	"clock": "Čas na tah", "clocks": ["bez limitu", "45 s", "1:30 min", "3 min"], "clock_about": "Běží jen při přemýšlení a ukáže se až ke konci. Když dojde, hraje další.",
	"time_out": "Čas vypršel, hraje další.", "goes_on": "Hra po síti běží dál.", "goes_left": "Na tah ti zbývá %s.", "lost": "Spojení se přerušilo.", "address_bad": "Tohle není adresa. Vypadá třeba takhle: 25.10.20.30",
	"host_newer": "Hostitel má novější verzi hry. Aktualizuj si ji a zkus to znovu.", "host_older": "Hostitel má starší verzi hry. Musí si ji aktualizovat.", "friend_newer": "Někdo se chtěl připojit s novější verzí hry. Aktualizuj si ji.", "friend_older": "Někdo se chtěl připojit se starší verzí hry. Musí si ji aktualizovat.", "row_host_newer": "novější verze", "row_host_older": "starší verze", "busy": "Tam už se hraje. Zkus to po zápase.", "full": "Tam už je plno.", "fault": "Hry se rozešly, zápas nejde dohrát.", "port": "Hru nejde založit. Neběží už na tomhle počítači jedna?",
	"wait": "Vybírá hostitel", "again": "Čeká se na hostitele", "yours": "Jsi na tahu", "plays": "Hraje kamarád", "plays_sub": "Teď je klepeto u něj.", "gone": "Kamarád odešel, hraje za něj počítač.",
	"dropped": "Kamarádovi vypadlo spojení", "back": "Kamarád je zpátky", "awaited": "Čeká se na kamaráda", "awaited_sub": "Vrátí se přes Hru po síti.", "awaited_for": "Počítač to vezme za %d s.", "stand_in": "Ať hraje počítač",
	"rejoin": "Vrátit se do hry", "reopen": "Otevřít znovu", "reopen_sub": "%s, %d. kolo", "returning": "Volám zpátky…", "returning_about": "Spojení vypadlo. Hostitel ti chvíli drží místo, zkouším to pořád dokola.",
	"closed": "Hostitel zápas zavřel. Až ho znovu otevře, můžeš se vrátit.", "left": "Hostitel hru ukončil."}
const CHAT := {"title": "Chat", "write": "Napiš zprávu…", "send": "Poslat", "mute": "Ztlumit", "empty": "Zatím ticho. Napiš něco, nebo {klikni na|vyber} hlášku.", "fast": "Pomalu, ostatní to nestíhají číst.",
	"close": "Zavřít", "older": "Starší", "newer": "Novější", "emoji": "Emoji", "mute_hint": "Ztlumit oznámení",
	"faces": ["Veselý krab", "Smích", "Naštvaný krab", "Smutný krab", "Zamilovaný krab", "Pohodář", "Překvapení", "Závrať", "Krabí klepeto", "Výbuch", "Blesk", "Srdce", "Bublina", "Lebka", "Káva", "Gumová kachnička", "Krevetový špíz", "Krevetový koktejl", "Trofej s klepetem", "Perla v mušli"],
	"quick": ["Ahoj!", "Dobrý tah!", "Au!", "Moje klepeto!", "Chvilku, přemýšlím…", "Pospěš si!", "Dobrá hra!", "Dáme odvetu?"]}
const NETS := {"home": "domácí síť", "hamachi": "Hamachi", "zerotier": "ZeroTier", "tailscale": "Tailscale", "radmin": "Radmin VPN"}
const GAMES := [
	["První hra", "Dojdi, prašť, urvi, nacvakni."],
	["Druhá hra", "Navíc bedny. Kdo neútočil, zapře se."],
	["Volná hra", "Devět korýšů, šestnáct modulů, pět den a Třesk."],
	["Souboj", "Jeden na jednoho. Dva útoky za tah a plné kapsy."],
	["Poslední krab", "Dva až čtyři hráči, každý za sebe. A voda se vaří."],
	["Šrotovné", "Body za všechno, co urveš. Bedny padají každé kolo."],
	["Král hromady", "Drž střed hřiště. Kdo tam stojí, ten vládne."],
]
const BATTLE := {"threat": "Fialový obrys: kam v příštím tahu dojde nebo zaútočí s tím, co má teď na sobě.", "threats": ["Dosah soupeřů", "Fialový obrys: kam v příštím tahu dojdou nebo zaútočí s tím, co mají teď na sobě."], "strength_note": "Síla je základní zranění. Náhled ukazuje skutečný výsledek.", "end": "Konec tahu", "sure": "Ještě jednou", "turn": "Hrají %s", "round": "Kolo %d z %d", "points": ["akčních bodů", "akční bod", "akční body"], "far": "Tam nedosáhneš", "near": "Moc blízko, poodstup", "line": "Jen v přímé řadě", "blocked": "Něco je v cestě", "done": "Už útočil",
	"held": "Drží!", "torn": "Urváno!", "out": "Vyřazen", "fall": "Do propasti", "broken": "Nabíječka v háji", "lost": "Pryč", "soon": "příští kolo", "chain": "Řetěz ×%d", "vent": "bouchne!", "stuck": "Přilepen!", "burst": "Bum!", "again": "Znovu!", "spin": "A mizíme!", "espresso": "+%d do Třesku", "swap": "Vyměnit", "brew": ["+%d kroků", "+%d krok", "+%d kroky"], "glue": "Přilepeno!", "empty": "Hotovo?",
	"steps": ["%d kroků", "%d krok", "%d kroky"], "hits": ["%d útoků", "%d útok", "%d útoky"], "wasted": ["%d kroků propadne", "%d krok propadne", "%d kroky propadnou"], "rest": ["zbude %d", "zbude %d", "zbudou %d"], "other": "další cíl (%d/%d)", "side": "směr", "choose": "vybrat směr", "yes": "potvrdit", "no": "zrušit", "aim": "klikni: potvrdit · pravé tlačítko: zrušit", "can_hit": "Ještě může útočit: %s", "can_walk": "Ještě může jít: %s", "nobody": "Nikdo není na dosah", "target": "cíl",
	"boss": "Vedoucí", "pocket": "Z kapsy!", "belt": "v kapse", "no_belt": "kapsa prázdná", "exit": "Podáno!", "boil": "Voda vře!", "thinks": "Hraje počítač", "plans": "Přemýšlí, kam s klepetem."}
## What a player should do, over the board.
## What the marks on the upper sign mean.
const LEGEND := {"rounds": "Ještě %d kol do konce, pak rozhodnou zbylé životy.", "last": "Poslední kolo. Rozhodnou zbylé životy.", "score": "Čísla jsou body. Vyhrává %d.", "chargers": "Blesky jsou nabíječky, které ještě stojí. Kdo přijde o obě, prohrál."}
const GOALS := {"giant_score": "Modul 1, vyřazení 2. Kanimiso: první modul 2, vyřazení 4. Do %d.", "giant_hill": "Víc korýšů na hromadě = bod. Kanimiso za dva. Do %d.",
	"crew": "Vyřaď všechny soupeře.",
	"chargers": "Vyřaď všechny soupeře, nebo znič obě nabíječky.",
	"score": "Urvaný modul 1 bod, vyřazený 2. Vyhrává %d.",
	"hill": "Kdo má na hromadě víc korýšů, bere v kole bod. Vyhrává %d.",
	"survive": "Vydrž do konce %d. kola.",
	"reach": "Dostaň někoho na zelené pole. Máš na to %d kol.",
	"boss": "Vyřaď vedoucího. Máš na to %d kol.",
	"last": "Poslední krab bere všechno. Od %d. kola vře voda od kraje.",
	"duel": "Jeden na jednoho. Za tah dva různé útoky.",
	"boil": "Vyřaď všechny. Od %d. kola vře voda od kraje.",
}
const RESULT := {"out": "vyřazení soupeři", "blown": "zničené nabíječky", "won": "Vyhráli %s", "draw": "Remíza", "again": "Odveta", "menu": "Menu", "torn": "urvané moduly", "rounds": ["kol", "kolo", "kola"], "chain": "nejdelší řetěz",
	"team": "Soupeři utekli bez krunýře.", "chargers": "Soupeřům došla šťáva, obě nabíječky jsou pryč.", "limit": "Došla kola, rozhodly zbylé životy.", "even": "Dno je zatím neutrální.",
	"last": "Ostatní jsou uvaření, urvaní nebo na útěku.", "score": "Nejvíc šrotu na hromadě.", "hill": "Hromada má nového krále.", "points": "body", "go": "Pokračovat", "retry": "Zkusit znovu", "map": "Na mapu",
	"mission_won": "Vyřízeno", "mission_lost": "Zamítnuto"}
## Small things to poke around the board: name, what became of it, and what it says in each of its acts.
const TOYS := {
	"shell": {"name": "Hřebenatka Jarmila", "about": "Bez líčidel neotvírá. Perly jen půjčuje.", "acts": [
		["No ahoj!", "Chodíš sem často?"],
		["Zavřít! Nejsem nalíčená!", "Tak. Teď se dívej."],
		["Ty chceš perlu, viď?", "Tfuj!", "Vrať ji, je půjčená."]]},
	"can": {"name": "Nájemník v plechovce", "about": "Bydlí v 1+kk bez oken. A bez kalhot.", "bar": "CENZURA", "acts": [
		["Obsazeno!"],
		["Sprchuju se!", "Podej mi ručník."],
		["…", "ZAVŘI TO!", "Tohle se nestalo."],
		["Dost! Stěhuju se!", "Tady mě nikdo nenajde."]]},
	"star": {"name": "Hvězdice na směně", "about": "Má pět minut pauzu. Od úterka.", "acts": [
		["Pět minut pauza."],
		["Ještě čtyři.", "Stíníš mi."],
		["Tak jo. Do práce!", "Vstávám. Vidíš to?", "Pro dnešek stačilo."]]},
	"anchor": {"name": "Josefova kotva", "about": "Nahoře už třetí den loví velrybu. Tuhle.", "acts": [
		["Hej! Kdo to byl?!", "Josef, ty saháš na kotvu?"],
		["Josefe, máme záběr!", "Josefe, kde máš botu?", "Vrať mi ji!"],
		["Táhni, Josefe!", "To bude velryba!", "Josefe. To je naše kotva."]]},
	"tire": {"name": "Rybka v pneumatice", "about": "Řidičák nemá. Paměť taky ne.", "acts": [
		["Kolečko a domů!", "Píp. Píp. Píp."],
		["Jedu na výlet!", "Kdo sem dal tu zeď?!", "Jé, pneumatika! Beru."],
		["Jedu i s garáží!", "Hele, já letím!", "…a sakra."]]},
	"urchin": {"name": "Ježek Bodlin", "about": "Hledá někoho na objetí. Zatím marně.", "acts": [
		["Obejmeme se?", "Promiň. To ty nervy."],
		["Hele, bublina!", "A takhle dopadnou všechny."],
		["Jenom konečky, prosím.", "…", "Nekoukej. Doroste to."]]},
	"duck": {"name": "Gumová kachnička", "about": "Ztratila vanu. Vana je ráda.", "acts": [
		["Kvík."],
		["…", "Vím, kde máš vanu."],
		["Pfffffffff!", "Nafoukni mě. Prosím."]]},
}
const FEATS := {"title": "Desatero", "link": "Desatero", "count": "%d z %d", "pop": "Desatero %d z %d", "back": "Zpět", "unknown": "Kdo to je?",
	"goal": ["Každý splněný úkol rozsvítí jednu nohu.", "Se všemi deseti vyleze a přidá se k tobě."],
	"done": ["Desátý korýš je tvůj.", "Najdeš ho při stavbě posádky ve volné hře."], "prize": "Langustina odemčena!",
	"list": {
		"swim": ["Neplavec", "Shoď útokem soupeřova korýše do propasti."],
		"back": ["Reklamace vyřízena", "Vyřaď soupeře modulem, který jsi předtím někomu urval."],
		"taxi": ["Taxi!", "Přesuň útokem vlastního korýše a ještě ten tah s ním někoho vyřaď."],
		"alibi": ["Alibi", "Ať soupeře odnese proud nebo dorazí sopouch. Tys tam nebyl."],
		"pair": ["Dva na jeden zátah", "Vyřaď dva soupeřovy korýše jediným útokem."],
		"soup": ["Polévka dne", "Nech soupeře uvařit. Voda vře v režimu Poslední krab."],
		"bare": ["Holými klepety", "Vyhraj zápas a ani jednou neútoč modulem z klepeta."],
		"last": ["Na poslední noze", "Vyhraj s posádkou, ze které zbyl jeden korýš s nejvýš 2 životy."],
		"nine": ["Plný počet", "Vyhraj s každým z devíti korýšů."],
		"boss": ["Šéf na talíři", "Dotáhni kampaň až k šéfovi a poraz ho."]}}
const FINDS := {"title": "Nálezy", "count": "%d z %d", "link": "Nálezy %d z %d", "pop": "Nález %d z %d!", "back": "Zpět", "unknown": "Ještě nenalezeno", "hint": "V útesu kolem hřiště se občas něco hýbe."}
const PAUSE := {"input_ready": "Příprava hráčů", "input_fixed": "Vyber svou frakci, barvu a ovládání. Posádka je v tomto režimu daná.", "input_lobby": "Kdo hraje, přepneš nahoře v panelu, dno vybereš dole. Obojí jde měnit jen v tomhle kroku.", "input_shared": "Cokoliv je po ruce", "input_keyboard": "Klávesnice & myš", "input_pad": "Ovladač", "input_missing": "Odpojený ovladač", "input_device": "Ovládání", "input_test": "Vyzkoušet vibrace", "input_player": "Hráč %d", "input_next": "Dál: Hráč %d", "input_step": "Krok %d/%d", "input_still": "Ovladač vibrace nehlásí", "input_confirm": "Vyber svou posádku, barvu a ovládání. Potvrzením předáš výběr dalšímu hráči.", "steam_native": "Steam Input · vlastní přiřazení", "steam_unbound": "Nepřiřazeno", "steam_legacy": "Steam emuluje Xbox. Znaky označují virtuální výstupy; vlastní přiřazení ověř ve Steamu.", "steam_first": "První útok", "steam_second": "Druhý útok", "steam_reset": "Celé hřiště", "steam_up": "Nahoru", "steam_down": "Dolů", "steam_left": "Vlevo", "steam_right": "Vpravo", "percent": "%d %%", "title": "Pauza", "help": "Nastavení a nápověda", "back": "Zpět do hry", "done": "Hotovo", "leave": "Opustit zápas", "leave_drill": "Zpět na cvičiště", "leave_host": "Zůstane uložený, znovu ho otevřeš v Hře po síti", "leave_guest": "Vrátit se můžeš, dokud se hraje", "leave_kept": "Zůstane uložený, dohraješ ho později",
	"tabs": ["Hra", "Ovládání", "Ovladač", "Pravidla", "Grafika"], "goal": "Teď jde o tohle", "keyboard": "Klávesnice a myš",
	"outputs": ["Stereo", "Sluchátka 3D", "Domácí kino"],
	"names": {"team_lights": "Světlo týmu", "output": "Zvukový výstup", "language": "Jazyk / Language", "music": "Hudba", "sound": "Zvuky", "tempo": "Rychlost", "voice": "Palubní počítač", "comics": "Komiks", "large": "Text v zápase", "calm": "Pohyb obrazu", "updates": "Nové verze",
		"pad": "Značky tlačítek", "ends": "Konec tahu", "buzz": "Vibrace", "swift": "Rychlost kamery", "dead": "Mrtvá zóna", "flipped": "Přiblížení"},
	"states": {"team_lights": ["zapnuto", "vypnuto"], "voice": ["mluví", "mlčí"], "comics": ["kreslí a žvaní", "vypnutý"], "large": ["větší", "běžný"], "calm": ["klidný", "plný"], "updates": ["hlídá", "nehlídá"], "flipped": ["obráceně", "nahoru blíž"]},
	"abouts": {"team_lights": "Podporované PlayStation ovladače svítí barvou svého týmu. Sdílený ovladač přebírá barvu hráče na tahu. Zásah blikne červeně, připravený Třesk světlo zesvětluje a poslední život ztmavuje.", "output": "Sluchátka 3D používají prostorový mix IEM. Domácí kino zachová hudbu vpředu a přidá prostorové odrazy. Bez vícekanálového výstupu zůstane stereo.", "language": "Celá hra se přepne hned.", "music": "Hudba v menu i v zápase.", "sound": "Rány, moře a tlačítka.", "tempo": "Jak rychle se odehraje, co kdo udělá. Na čas k přemýšlení to nemá vliv.", "voice": "Suché poznámky lodi nad hřištěm.", "comics": "Kresby při ráně a hlášky v bublinách.", "large": "Karty, čísla a nápověda přes hřiště budou o pětinu větší. Hodí se na malé obrazovce i na gauči.", "calm": "Bez otřesů, houpání kamery, zpomalených záběrů a blikání.", "updates": "Hra se při spuštění podívá, jestli na GitHubu není novější. Nic víc neposílá.",
		"pad": "Automaticky podle ovladače. Pokud značky nesedí, vyber rozložení ručně. Nativní Steam Input používá přímo přiřazení akcí.", "ends": "Podržením se tah neukončí omylem. Dva stisky jsou pohodlnější, když se tlačítko drží špatně.", "buzz": "Rány, nárazy a pády ucítíš v ruce.", "swift": "Jak rychle pravá páčka otáčí a přibližuje.", "dead": "Jede kamera sama? Přidej, páčka je ošoupaná.", "flipped": "Kam se pravou páčkou přibližuje: nahoru, nebo dolů."},
	"version": "Verze %s", "hold": "Podrž…", "layout": "Rozložení", "ends": ["podržením", "dvěma stisky"], "buzzes": ["vypnuté", "jemné", "plné"], "lost": "Ovladač se odpojil", "lost_about": "Připoj ho a jeď dál, nebo pokračuj myší a klávesnicí.", "marks": ["Automaticky", "Xbox", "DualShock 4", "DualSense", "Switch Pro", "Steam Deck", "Univerzální"],
	"pad": "Ovladač", "pad_try": "Zmáčkni cokoliv a rozsvítí se to.", "pad_none": "žádný není připojený"}
const PICTURE := {"title": "Grafika", "own": "Vlastní", "on": "zapnuto", "off": "vypnuto", "speed": "snímků za sekundu", "reset": "Vrátit výchozí",
	"names": {"window": "Zobrazení", "vsync": "Synchronizace (VSync)", "fps": "Nejvíc snímků za sekundu", "preset": "Kvalita", "scale": "Rozlišení scény", "edges": "Vyhlazení hran", "shadows": "Stíny", "ao": "Stíny v koutech", "glow": "Záře", "blur": "Rozostření dálky", "fans": "Fanoušci na útesu"},
	"window": ["V okně", "Bez okrajů", "Celá obrazovka"], "fps": ["Bez omezení", "30", "60", "120", "144"], "preset": ["Nízká", "Střední", "Vysoká", "Nejvyšší"],
	"scale": ["Automaticky", "100 %", "85 %", "70 %", "55 %"], "edges": ["Vypnuté", "2×", "4×", "8×"], "shadows": ["Vypnuté", "Hrubé", "Jemné", "Nejjemnější"], "vsync": "", "ao": "", "glow": "", "blur": "", "fans": ""}
const HELP := [
	["Tah", "Korýš má 3 kroky (Stejnonožec 2) a 1 útok, v Souboji a Posledním krabovi 2 různé. Po posledním útoku chodí jen s lodní vrtulí. Začínající tým má v prvním tahu 2 kroky."],
	["Urvání", "Síla je základní zranění. Rána silou 2 a víc urve modul z klepeta, náraz ze zad. Urvání omezí zranění na 1. Obrana a bonusy ho mění, náhled ukáže výsledek."],
	["Moduly", "Šlápni na modul a je tvůj. Máš plno? {Klikni na svého korýše|Potvrď na svém korýši tlačítkem [pad:a]} a vyměň ho. Bílé zásoby pomůžou hned."],
	["Zapření", "Kdo neútočil a není v bublině, se na konci tahu zapře: nejde posunout a zranění má o 1 menší. Zruší to jeho další tah, Bublina, Katapult i Třesk. Od druhé hry."],
	["Třesk", "Ztracený život i urvaný modul dají 1 bod, pád do propasti 2. Plný ukazatel stačí na jeden Třesk, ten cílům zruší i zapření. Od volné hry."],
	["Výhra", "Vyřaď celou soupeřovu posádku, nebo znič obě nabíječky. Po dvanácti kolech rozhodnou zbylé životy. Jiné hry mají svůj cíl napsaný nahoře."],
]
const KEYS := [["1  2  3", "dva útoky a Třesk"], ["Tab", "další korýš"], ["Mezerník", "konec tahu"], ["Z", "krok zpět"], ["Q  E", "otočit kameru"], ["Kolečko", "přiblížit ke kurzoru"], ["W A S D", "posunout, i pravým tlačítkem"], ["C", "celé hřiště"], ["V", "podržet: dosah soupeřů"], ["F11", "celá obrazovka"], ["T", "chat ve hře po síti"], ["Šipky  Enter", "nabídky bez myši, Q a E mění volbu"]]
## The same for a gamepad; the names of buttons are those of Glyph.
const KEYS_PAD := [["ls  dpad", "vybrat pole, stisk: chat"], ["a", "jít, udeřit, vyměnit"], ["b", "zrušit, krok zpět"], ["x  y", "dva útoky"], ["rt", "Třesk"], ["lb  rb", "předchozí / další korýš"], ["view", "konec tahu"], ["rs", "kamera, stisk: celé hřiště"], ["lt", "rada, podržet: dosah soupeřů"], ["menu", "pauza"]]
## The page with the outline: what a button does in a match, and in the menus.
const PAD_MAP := {"lt": ["rada, dosah soupeřů", ""], "lb": ["předchozí korýš", "v menu: měnit volbu"], "ls": ["vybrat pole", "stisk: chat po síti"], "dpad": ["vybrat pole", "v menu: výběr"],
	"rt": ["Třesk", ""], "rb": ["další korýš", "v menu: měnit volbu"], "y  x": ["dva útoky", "znovu: další cíl"], "b": ["zrušit, krok zpět", "v menu: zpět"], "a": ["jít, udeřit, vyměnit", "v menu: potvrdit"],
	"rs": ["otočit a přiblížit", "stisk: celé hřiště"], "view": ["konec tahu", ""], "menu": ["pauza", "v menu: hlavní tlačítko"]}

## [title, one sentence, what the player does to move on]
const LESSONS := [
	[
		["Jdi", "{Klikni na|Vyber pomocí [pad:move]} svítící pole{.| a potvrď tlačítkem [pad:a].}", "move"],
		["Prašť", "Dojdi k soupeři a {klikni na něj|vyber ho a potvrď [pad:a]}. Napřed uvidíš, co se stane.", "attack"],
		["Urvi", "Humr rve klepeta. Utržený modul tlumí ránu na nejvýš 1 život. Kreveta a krab srážejí věci ze zad nárazem.", "read"],
		["Nacvakni", "Šlápni na modul na zemi a je tvůj.", "read"],
		["Konec tahu", "Hotovo? {Pusť k myši soupeře|Ukonči tah tlačítkem [pad:end] a předej ovladač}.", "turn"],
	],
	[
		["Bedna", "Kde je stín, tam příští kolo spadne modul nebo krabička, která vrátí životy. Buď tam první!", "read"],
		["Zapření", "Kdo neútočil, zapře se. Neposuneš ho a rána ho bolí míň.", "turn"],
	],
	[
		["Kdo co umí", "Najeď {myší|pomocí [pad:move]} na korýše nebo na pole a přečti si to.", "read"],
		["Třesk", "Každá ztráta tvůj tým rozzlobí. Až se ukazatel naplní, má jeden korýš svou největší ránu{.| na [pad:rt].}", "read"],
		["Tvoje posádka", "Každý umí něco jiného. Zkus je spojit do řetězu!", "attack"],
	],
	[
		["Dva útoky", "Za tah smíš zaútočit dvakrát, pokaždé jinak{.| ([pad:x] a [pad:y]).} Kroky ti mezi tím nepropadnou.", "attack"],
		["Kapsa", "Co je v kapse, to si na začátku tahu nasadíš na prázdné místo.", "read"],
	],
	[
		["Každý za sebe", "Dva útoky za tah, náhradní díly v kapse a žádní kamarádi.", "read"],
		["Vařící voda", "Od třetího kola vře kraj. Kdo v ní zůstane, přijde každé kolo o 2 životy.", "read"],
	],
	[["Šrotovné", "Za urvaný modul je bod, za vyřazeného korýše dva. Skóre vidíš nahoře.", "attack"]],
	[["Hromada", "Žluté pole uprostřed je hromada. Na konci kola boduje, kdo jich tam má víc.", "move"]],
]
const NEXT := "Další"
const SKIP := "Přeskočit"
const GOT_IT := "Jasně"

## Words inside the drawings.
## What comes from the stands: when it goes well for theirs, and when it does not.
const CROWD := {
	"joy": ["Urvi mu to!", "Ještě jednou!", "Tohle si nahraju!", "Klepeta nahoru!", "To byl MŮJ korýš!", "Tak to má být!", "Přidej na voltech!"],
	"woe": ["Reklamace!", "Soudce je slepýš!", "Já chci vrátit vstupné!", "To se spraví. Drátem.", "Nekoukej, malej.", "To nic, má jich osm."],
}
const SHOUTS := {
	"tear": ["Křup!", "Rup!", "Urváno!", "Prásk a je to!", "Moje!"],
	"bump": ["Prásk!", "Bum!", "Duc!", "Křach!", "Bác!"],
	"out": ["Vyřízen!", "Bez krunýře!", "Šmytec!", "Padla!"],
	"fall": ["Žbluňk!", "Pápá!", "Hopla!"],
	"burst": ["Kabum!", "Řach!"],
	"charger": ["Bum!", "Zkrat!"],
}
## What makes them talk, the rarest first, and how often.
const QUIPS := {
	"rare": {
		"clown": "Kdo je teď šašek?",
		"crusty": "Klaun Krusty? To je můj bratranec!",
		"krabs": "Tohle bych v Křupavém krabovi zpeněžil!",
		"sebastian": "Krab Sebastian by ze mě neměl radost.",
		"ariel": "Tak o tomhle Ariel nezpívala!",
		"dory": "Co by udělala Dory? Zapomněl jsem.",
		"nemo": "Místo Nema jsme našli problém.",
		"zoidberg": "Kde je doktor Zoidberg, když ho potřebuju?",
		"law": "Nasadíme klepeta!",
		"magnet": "Přitažlivá nabídka!",
		"anemone": "Sasanko, pusť mě!",
		"dance": "Zatančíme si?",
		"sideways": "To šlo těsně bokem.",
		"depth": "Řešení tohohle problému jde dost do hloubky.",
		"houston": "Houstone, máme krablém.",
		"barnacle": "Jeden vilejš vládne všem",
	},
	"out": {"any": ["Mámo, já chci domů!", "Nekoukejte, jsem nahatý!", "To byl služební krunýř!", "Volejte pojišťovnu!", "Já tu byl stejně jen na záskok.", "Dejte vědět, jak to dopadlo!"],
		"lobster": ["Ale do vařící vody nejdu!"], "hermit": ["Ta plechovka byla v nájmu!"], "shrimp": ["Prásk… a byl jsem to já."], "crab": ["Odcházím. Bokem, ale odcházím."], "boxer": ["Ručník! Kdo hodil ručník?"], "fiddler": ["Přídavek nebude."], "crayfish": ["Odcházím. Pozpátku, ať na vás vidím."], "isopod": ["Odcházím. Ani jste mě neobjali."], "spiny": ["Ztrácím signál!"], "scampi": ["Zahrabte mě, prosím."]},
	"fall": {"any": ["Je tu nějak hluboko…", "Tohle nebylo na mapěěě!", "Pošlu pohled!"]},
	"tear": {"any": ["Hele! To bylo přišroubované!", "Vrať to, mám na to účtenku!", "To byl dárek od babičky!", "Ještě to bylo na splátky!", "Au. A zase au."],
		"lobster": ["Moje levá pravá!", "Dr. Zoidberg slíbil, že to doroste!"], "crab": ["Bez toho nenaberu ani písek!"], "shrimp": ["Zloději!"], "hermit": ["Mně taky? Já mám jen plechovku!"], "boxer": ["Pod pás!"], "fiddler": ["Kdo mi vypnul basy?"], "crayfish": ["Kdo mi couvl do klepeta?"], "isopod": ["Čím mám teď objímat?"], "spiny": ["A zrovna jsem jedno klepeto měla!"], "scampi": ["To jsem si zrovna půjčila!"]},
	"snap": {"any": ["Sedí jak ulité!", "Kdo to najde, toho to je.", "Ještě teplé.", "Přesně moje velikost.", "Děkuji, nemusíte balit."],
		"lobster": ["Konečně pořádný příbor."], "crab": ["To uvezu. To uvezu taky.", "Jsem jako kočka. Miluju krabice!"], "shrimp": ["Teď to teprve bude rána!"], "hermit": ["Do plechovky se vejde všechno."], "boxer": ["Vyšší váhová kategorie!"], "fiddler": ["Konečně pořádný nástroj."], "crayfish": ["Tohle odtáhnu. Tohle taky."], "isopod": ["Zmáčknu to a uvidíme."], "spiny": ["Konečně klepeto! Teda skoro…"], "scampi": ["Jen si to půjčím. Napořád."]},
	"use": {"any": ["Prošlé? To je v moři všechno.", "Už zase cítím všech deset nohou.", "Příbalový leták jsem snědl taky.", "To bylo dobré. Je tam ještě jedna?"], "espresso": ["Slyším barvy.", "Proč všichni mluvíte tak pomalu?", "Ještě jedno a vidím do zítřka.", "Klid. Jsem úplně klidný. KLIDNÝ."]},
	"refit": {"any": ["Mám ještě jednu!", "Náhradní díly jsou základ.", "Kapsy nejsou jen na klíče."]},
	"bump": {"any": ["Kdo sem dal tu skálu?", "To nic, tu mám odjakživa.", "Au, moje záda!", "Parkovat umím líp."], "hermit": ["Další promáčklina."]},
	"held": {"any": ["Ani se nehnu.", "Je to všechno?", "To lechtá.", "Zkus to znovu, já počkám."]},
	"bubble": {"any": ["Haló? Je tu špatný signál.", "Prosím, neťukat na sklo!", "Pozor, křehké!"]},
	"stuck": {"any": ["Ona mě drží za ruku!", "Buď je to láska, nebo lepidlo.", "Já už jsem zadaný!"]},
	"burst": {"any": ["Tak proto se tomu říká jednorázové.", "Zvoní mi v tykadlech!"]},
	"scald": {"any": ["Kdo přidal bobkový list?", "Horké! Horké! Horké!"], "lobster": ["Tenhle recept znám. Nelíbí se mi."]},
	"exit": {"any": ["Dobrý den, já jdu jen na chvilku!"]},
	"win": {"any": ["A teď oběd!", "Kdo další?", "Šroubky si nechám.", "Říkal jsem, že to půjde. Bokem.", "Klepeto dolů, kdo prohrál!"]},
	"turn": {"rival": ["crayfish", "Doufám, že nechytím raka!"], "any": ["Tak kdo z koho?", "Mám hlad a harpunu.", "Kdo si hraje s ohněm, má uvařeno.", "Dneska cítím, že někomu něco urvu.", "Zub za zub, klepeto za klepeto."],
		"lobster": ["Nabroušeno.", "Humr Simpson. Kde mám koblihu?"], "crab": ["Z cesty, široký náklad!"], "shrimp": ["Zacpěte si uši."], "hermit": ["Radši bych zůstal doma. Aha, já jsem doma.", "Rak & Roll!"], "boxer": ["Pravačka, levačka, prosím frontu.", "Stomatopod tě pošle na stomatologii.", "Nové Strašecí, okres Rakovník. To není náhoda."], "fiddler": ["A teď přijde refrén!"], "crayfish": ["Píp. Píp. Píp.", "Můj bratranec z Číny jí zásadně korýži."], "isopod": ["Kdo chce obejmout?", "Hemolymfa není voda."], "spiny": ["Dva kroky odstup, prosím."], "scampi": ["Deset nohou a všechny levé.", "Kdo jinému jámu kopá, jsem já."]},
}

## The ship computer: at most one short sentence per action, the rarest thing first.
const COMPUTER := {
	"bang": ["Doporučená dávka vzteku překročena.", "Toto použití není popsáno v návodu.", "Pojistný ventil otevřen. Všechny."],
	"charger": ["Nabíječka odpojena. Faktura přijde poštou.", "Výpadek proudu. Zkuste to vypnout a zapnout.", "Pojistky v pořádku. Nabíječka ne."],
	"fall": ["Člen posádky opustil mapu.", "Propast hlásí nový přírůstek."],
	"out": ["Krunýř odložen. Prosím, nedívejte se.", "Posádka utíká bez kalhot.", "Pracovní poměr ukončen dohodou.", "Děkujeme za spolupráci. Krunýř vraťte na recepci."],
	"lost": ["Modul spadl do propasti. Reklamace zamítnuta.", "Modul uložen do hlubinného archivu."],
	"claw": ["Klepeto odpojeno. Záruka se na to nevztahuje.", "Pozor, volně létající klepeto.", "Chybí jedno klepeto. Zkontrolujte kapsy.", "Klepeto změnilo majitele. Přepis v technickém průkazu je na vás."],
	"back": ["Zádový modul uvolněn. Šroubek přebývá.", "Náklad se posunul. Hodně.", "Záda prázdná. Páteř děkuje."],
	"burst": ["Pancíř zafungoval. Jednou."],
	"stuck": ["Člen posádky navázal vztah se sasankou."],
	"erupt": ["Podlahové topení zapnuto."],
	"bubble": ["Posádka zabalena do bublinkové fólie."],
	"attract": ["Magnet: co je tvoje, to je moje."],
	"snap": ["Nalezen neoriginální díl. Funguje líp.", "Cizí modul přijat. Heslo bylo 1234.", "Aktualizace zařízení proběhla násilím."],
	"use": ["Zásoby vydány bez razítka.", "Použito. Obal prosím do tříděného odpadu."],
	"crate": ["Zásilka doručena. Podpis není nutný."],
	"boil": ["Teplota vody: na polévku.", "Prosíme humry, aby zachovali klid."],
	"scald": ["Někdo se právě vaří. Doporučuji koření."],
	"join": ["Dorazila posila. Neohlášená, jako vždy.", "Další zákazník ve frontě."],
	"refit": ["Náhradní díl vyndán z kapsy. Chytré."],
	"furious": ["Posádka je naštvaná. Třesk nabitý.", "Tlak v kotli: dostatečný."],
	"hurt": ["Zásah."],
}
## While the game starts and while a match is being built. `lines` belong under the passes: "any" is for whoever has none of their own.
const LOADING := {"start": "Fotíme posádku na průkazy…", "secret": "CENZUROVÁNO", "going": "Ponor na místo",
	"lines": {"any": ["Prosíme, neusmívat se.", "Platí do vylovení.", "Podoba čistě náhodná."],
		"crab": ["Zepředu to nejde. Umí jen bokem.", "Druh průkazu: řidičský, bagr."], "lobster": ["Klepeta prosím mimo záběr.", "Alergie: vroucí voda."],
		"shrimp": ["Prasklo sklo. Fotíme znovu.", "Zvláštní znamení: rány."], "hermit": ["Trvalé bydliště: na zádech.", "Sundejte prosím plechovku. Ne?"],
		"boxer": ["Fotograf je zpátky za týden.", "Vidí nás. Všechny. Najednou."], "fiddler": ["Mával. Zase rozmazaný.", "Oči se nevešly do rámečku."], "crayfish": ["Sladkovodní. Vodu si nosí s sebou.", "Přišel poslední. Tvrdí, že couval první."], "isopod": ["Pět let nejedl. Prý není co slavit.", "Přišel nás obejmout. Fotograf leží."], "spiny": ["Tykadla se nevešla. Zbytek taky ne.", "Chytá sedmdesát stanic. A všechny soupeře."], "scampi": ["Průkaz až po deseti razítkách."], "giant": ["Nevejde se do záběru."], "toy": ["Ztráty a nálezy. Nekoukat."],
		"saw": ["Příruční zavazadlo."], "harpoon": ["Prodlužovací kabel na ryby."], "battery": ["Nabito. Prosím nelízat."], "weight": ["Od pondělí cvičíme."],
		"magnet": ["Smazal nám kartu do foťáku."], "bubble": ["Hračka od tří let."], "hammer": ["Na jemnou mechaniku."], "torch": ["Pod vodou hoří. Neptejte se."],
		"eel": ["Přívod 230 V, rodokmen přiložen."], "mortar": ["Pošta. Doručujeme shora."], "catapult": ["Kdo si na to sedl?"], "plunger": ["Použitý jen jednou. Víc neříkej."], "rocket": ["Sedět se s tím nedá."], "armor": ["Jednorázové. Doslova."], "propeller": ["Vyfotit se nechala. Pak ujela."], "speaker": ["Sousedi si stěžovali. Už ne."],
		"kit": ["Prošlé jen trochu."], "brew": ["Dává ti ploutve."], "glue": ["Průkaz nejde odlepit od stolu."], "espresso": ["Spánek je pro ryby."],
		"reef": ["Slunný byt, tekoucí voda všude."], "vents": ["Byt s podlahovým topením."], "garden": ["Přilnavé sousedství."], "wreck": ["Nutná menší rekonstrukce."], "mud": ["Průchozí byt, dva vchody."]},
	"dive": ["Jsme tam? A teď?", "Kdo měl poslední klíče od ponorky?", "Pásy nemáme. Krunýř musí stačit.", "Jen si odskočím. Bokem.", "Vypnul jsem doma troubu?", "Návod jsem četl. Obrázky byly hezké.",
		"Reklamace přijímáme jen písemně.", "Kdo nemá klepeto, ať zvedne klepeto.", "Hlavně se tvařte draze.", "Tlak v uších? To je tlak na výkon."]}
const CHAINS := {4: "Dvojitý servis!", 6: "Generálka zdarma!", 8: "VÝPRODEJ NÁHRADNÍCH DÍLŮ!"}
