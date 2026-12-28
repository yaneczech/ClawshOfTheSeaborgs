class_name WordsCs
## The game in Czech, the language it was written in. English is in WordsEn; everybody reads Words.

const SIDES := ["vrakaři", "hlubináři", "medúzáři", "řasnáči"]      # the factions; their signs are Ui.MARKS
const NAMES := {"crab": "Krab", "shrimp": "Kreveta", "lobster": "Humr", "hermit": "Poustevníček", "boxer": "Strašek", "fiddler": "Houslista", "crayfish": "Rak", "isopod": "Stejnonožec", "spiny": "Langusta", "charger": "Nabíječka",
	"saw": "Motorová pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "hammer": "Bourací kladivo", "torch": "Hořák", "eel": "Elektrický úhoř", "mortar": "Minomet", "catapult": "Odpalovací pružina", "plunger": "Přísavka", "rocket": "Raketový zadeček", "armor": "Reaktivní pancíř", "propeller": "Lodní vrtule", "speaker": "Basová bedna", "kit": "Krabička poslední záchrany", "brew": "Energeťák", "glue": "Vteřinové lepidlo", "espresso": "Espresso"}
const SHORT := {"saw": "Pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "hammer": "Kladivo", "torch": "Hořák", "eel": "Úhoř", "mortar": "Minomet", "catapult": "Pružina", "plunger": "Přísavka", "rocket": "Raketa", "armor": "Pancíř", "propeller": "Vrtule", "speaker": "Basy", "kit": "KPZ", "brew": "Energeťák", "glue": "Lepidlo", "espresso": "Espresso"}
const NICKS := {"crab": "Bagr", "shrimp": "Prásk", "lobster": "Kudla", "hermit": "Plechovka", "boxer": "Boxer", "fiddler": "Maestro", "crayfish": "Couvák", "isopod": "Mazel", "spiny": "Anténa"}
const TRAITS := {"hermit": "Plechovka: první rána v kole mu ubere o 1 méně.", "isopod": "Těžká váha: za tah ujde jen 2 pole.", "spiny": "Bez klepet: na souseda vlastním útokem nedosáhne."}
const STATES := {"bubbled": "V bublině: kdo do něj strčí, pošle ho až k nárazu.", "stuck": "Přilepený: tenhle tah nikam nedojde, ale útočit může."}
const BIOMES := {
	"reef": ["Útes", "Mořský proud a propasti."],
	"vents": ["Sopouchy", "Každé druhé kolo to bouchne. Nestůj vedle!"],
	"garden": ["Sasanky", "Koho do nich strčíš, ten se přilepí."],
	"wreck": ["Vrakoviště", "Hodně zdí a víc modulů na zemi."],
}
const CREW := {"before": "Předtím %s", "title": "Postav posádku", "solo": "Vyber si krunýř", "hint": "{Šipkami|Pomocí [pad:lb] / [pad:rb]} vyměň korýše i modul. Kdo hraje, přepneš nahoře v panelu.", "side": "Frakce: znak a jméno, umí všechny totéž. Barvu si vybereš vedle.", "worn": "na sobě", "pocket": "v kapse", "empty": "Tohle místo je volné. Tlačítkem nahoře někoho posaď.", "fight": "Do boje", "shuffle": "Zamíchat", "back": "Zpět"}
const ATTACKS := {
	"shove": ["Strk", "Souseda zraní za 1 a odstrčí do strany, kterou vybereš."],
	"blast": ["Prásk", "První v řadě do 3 polí odletí o 2. Samo to nezraní."],
	"snip": ["Cvak", "Souseda zraní za 2 a urve mu klepeto."],
	"saw": ["Pila", "Souseda zraní za 3 a urve mu klepeto."],
	"harpoon": ["Harpuna", "První v řadě do 3 polí zraní za 1 a přitáhne k tobě."],
	"roll": ["Kutálka", "Dovalí se až o 3 pole a odstrčí, do čeho narazí."],
	"punch": ["Raz dva", "Souseda zraní dvakrát za 1. Koho vyřadí, po tom útočí znovu."],
	"slap": ["Facka", "Souseda zraní za 1 a posune o 1 pole kolem sebe. Stranu vybíráš."],
	"kick": ["Kopanec", "Souseda zraní za 2 a odskočí o pole dozadu. Když nemá kam, zraní jen za 1."],
	"press": ["Lis", "Souseda zraní za 1. Když má za sebou skálu, okraj nebo kohokoliv, tak za 3."],
	"lunge": ["Výpad", "Přesně na 2 pole v řadě zraní za 2, i přes korýše a propast. Přes skálu ne."],
	"magnet": ["Magnet", "Do 3 polí sebere soupeři záda. Ležící modul přitáhne až ze 4."],
	"bubble": ["Bublina", "První v řadě do 3 polí zavře do bubliny. Kdo do něj strčí, pošle ho až k nárazu."],
	"hammer": ["Kladivo", "Souseda zraní za 1 a odpálí ho rovně o 2 pole."],
	"plunger": ["Přísavka", "Chytne se první věci v řadě do 3 polí a přitáhne tě k ní. Soupeře zraní za 1. Skála i kamarád drží taky."],
	"catapult": ["Katapult", "Souseda zraní za 1 a přehodí ho přes hlavu hned za tebe. Zapřeného taky."],
	"torch": ["Hořák", "Plamen přes 2 pole: prvního zraní za 2, toho za ním za 1. I tvého!"],
	"eel": ["Výboj", "V řadě do 2 polí zraní za 1 a přeskočí na všechny vedle cíle. I na tvoje!"],
	"mortar": ["Mina", "Přesně na 3 pole, i přes skály a mimo řadu, zraní za 2."],
	"plow": ["Buldozer", "Souseda zraní za 2 a hrne ho před sebou až o 4 pole."],
	"boom": ["Tsunami", "Všechny soupeře do 2 polí zraní za 1 a odhodí o 2."],
	"whirl": ["Mlýnek", "Všechny soupeře kolem sebe zraní za 3 a odhodí o 1."],
	"trade": ["Stěhování", "S jiným korýšem si vymění místo i moduly. Pak smí ještě chodit a útočit."],
	"uppercut": ["Zvedák", "Souseda zraní za 4 a odhodí o 3."],
	"clap": ["Potlesk", "Sousedy otočí kolem sebe o 2 pole, i vlastní. Soupeře zraní za 2."],
	"tow": ["Odtah", "Souseda zraní za 3 a přehodí ho přes záda až o 3 pole za sebe."],
	"hug": ["Objetí", "První soupeře ve všech řadách do 2 polí přitáhne k sobě a zraní za 2."],
	"skewer": ["Špíz", "Napíchne všechny soupeře na 2 polích v řadě, každého zraní za 3."],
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
}
const TIP := "Kdy: %s"
## The training ground: name, what to do, and what it is good for.
const DRILLS := {
	"snip": ["Urvi a nacvakni", "Humr cvakne krabovi kladivo. Pak pro něj dojdi svým krabem.", "Kdo přišel o klepeto, ztratil druhý útok. Modul padá za něj, tak měj poblíž někoho s prázdným klepetem."],
	"shove": ["Do skály", "Natlač humra do skály, ať mu odletí baterie. Krab strká šikmo a stranu vybíráš {myší|pomocí [pad:move]}.", "Náraz bere modul ze zad a ještě ubere život. Napřed najdi skálu, pak teprve místo, odkud strčit."],
	"blast": ["Do propasti", "Krab má plno životů. Jednou ranou je po něm: odfoukni ho do propasti.", "Propast nekouká na životy. Kreveta fouká rovně o 2 pole, takže si stoupni přesně naproti."],
	"roll": ["Z velké dálky", "Dokutálej se s poustevníčkem do krevety a shoď ji.", "Kutálka tě doveze a ještě strčí o 1. Cesta musí být rovná a volná."],
	"punch": ["Dva za jeden tah", "Strašek má vyřadit oba dva. Koho vyřadí, po tom smí o krok dál a znovu.", "Strašek dorazí všechno, co má 2 životy a míň. Nech si ho nakonec."],
	"slap": ["Dokola", "Pošli kraba do propasti. Houslista ho posune kolem sebe a stranu vybíráš {myší|pomocí [pad:move]}.", "Facka neodhazuje, točí. Hledej místo, odkud je propast vedle tebe i vedle oběti."],
	"kick": ["Na zpátečku", "Vyřaď kraba. Rak kopne za 2, jen když má za zády volné pole.", "Rak po kopanci odskočí. Se skálou za zády kope jen napůl."],
	"press": ["Do lisu", "Vyřaď humra jednou ranou. Lis drtí za 3, jen když má humr za sebou skálu.", "Zeď nemusí být skála. Stačí okraj hřiště nebo kdokoliv, i tvůj kamarád."],
	"lunge": ["Držet odstup", "Vyřaď straška. Langusta bodá přesně na 2 pole, tak si nestoupej hned k němu.", "Výpad letí i přes propast a přes kohokoliv. Zastaví ho jen skála."],
	"harpoon": ["Přes propast", "Stoupni si naproti straškovi, ať je propast mezi vámi. A zatáhni.", "Harpuna přitahuje. Co je mezi vámi, do toho oběť vletí."],
	"hammer": ["Rovně a daleko", "Propast je dvě pole za poustevníčkem. Najdi místo, odkud ho tam kladivo pošle.", "Kladivo odpálí o 2 rovně od tebe. Strk by na to nestačil."],
	"torch": ["Dva za sebou", "Spal oba jedním plamenem.", "Plamen projde i prvním. Musíš stát hned vedle něj a druhý musí být přesně za ním."],
	"eel": ["Do hloučku", "Zasáhni výbojem všechny tři.", "Výboj skočí na všechny vedle zasaženého. Miř na prostředního a svoje drž dál."],
	"mortar": ["Přes skálu", "Kreveta se schovala za skálu. Jsi moc blízko, poodstup.", "Minomet střílí přesně na 3 pole, i mimo řadu. Dva kroky od soupeře je k ničemu."],
	"plunger": ["Instalatér letí", "Straškovi zbývá 1 život a mezi vámi je propast. Stoupni si do řady a přisaj se na něj.", "Harpuna tahá soupeře k tobě, přísavka tebe k němu. Přes propast přeletíš a dopadneš těsně před cíl."],
	"catapult": ["Přes hlavu", "Krab se zapřel. Stoupni si mezi něj a propast a hoď ho za sebe.", "Pružina hází dozadu a zapření proti ní nepomůže. Propast měj za zády ty, ne soupeř."],
	"propeller": ["Uřízni a ujeď", "Cvakni krabovi pilu a dojeď si pro ni. S vrtulí ti kroky po útoku zůstanou.", "Napřed udeř, pak teprve choď. Každý krok před útokem ti bude chybět po něm."],
	"crash": ["Dva do sebe", "Naraz straška do kraba. Oba přijdou o záda.", "Srážka bolí oba. Dva soupeři vedle sebe jsou stejně dobří jako skála."],
	"speaker": ["Pořádně nahlas", "Krab má 3 životy a humr dává za 2. Přiveď k němu krevetu s basy a pak cvakni.", "Basy zesílí první ránu každého, kdo stojí vedle. Napřed ať dojde bedna, pak teprve bij."],
	"magnet": ["Svlékni ho", "Pancíř pohltí první ránu. Seber ho magnetem, pak ať udeří humr pilou.", "Pořadí rozhoduje: napřed ten, kdo svléká, pak ten, kdo bije."],
	"bubble": ["Zapřený krab", "Krab se zapřel a nejde odstrčit. Zavři ho do bubliny a pak do něj foukni.", "Bublina zruší zapření a oběť letí, dokud do něčeho nenarazí. Nebo nespadne."],
	"friend": ["Hoď kamaráda", "Na straška je humr daleko. Vyber krevetu, {zmáčkni Prásk|stiskni [pad:x] (Prásk)} a foukni do humra.", "Kamaráda to nebolí a kroky mu zůstanou. Na svoje musíš útok napřed zvolit {tlačítkem útoku|tlačítkem [pad:x] nebo [pad:y]}."],
	"bang": ["Třesk", "Všichni tři jsou zapření. Doběhni mezi ně, {zmáčkni Tsunami a klikni na sebe|stiskni [pad:rt] (Tsunami) a potvrď [pad:a]}.", "Proti Třesku se nikdo nezapře. Šetři si ho na chvíli, kdy trefí víc soupeřů."],
}
const DRILL := {"title": "Cvičiště", "menu": "Cvičiště", "rows": ["Vlastní útoky", "Moduly", "Dohromady"], "status": "Cvičení %d z %d", "count": "%d z %d", "back": "Zpět", "start": "Začít %d. cvičení", "here": "Začni tady", "on": "Pokračuj tady", "again": "Projít znovu",
	"show": "Ukaž mi to", "watch": "Dívej se", "yours": "A teď ty", "retry": "Znovu", "won": "Povedlo se!", "missed": "Tudy ne", "missed_about": "Dej Znovu. Nebo si to nech ukázat.", "onto": "Do kampaně", "more": "Další cvičení", "step": "Krok %d z %d", "pause": "Krokovat", "go": "Další krok", "walks": "%s jde na označené pole.", "hits": "%s použije %s.",
	"why": {"far": "%s už nemá kroky a na nikoho nedosáhne. Napřed se přibliž, pak teprve útoč.", "fall_none": "Nikdo do propasti nespadl. Stoupni si tak, aby byla přesně ve směru rány.", "fall_held": "Soupeř se zapřel a nikdo ho neposune. Napřed zruš zapření.", "fall_some": "Do propasti spadl jen %d z %d. Najdi místo, odkud je zasáhneš všechny.",
		"out": "Vyřazeno %d z %d. Zkus jiné místo nebo jiné pořadí.", "claw": "Klepeto mu zůstalo. Urve ho jen rána za 2 a víc.", "wear": "Klepeto je dole, ale nikdo si pro něj nedošel. Šlápni na něj tím, kdo má prázdno.", "back": "Modul na zádech zůstal. Soupeř musí do něčeho narazit.", "back_some": "O záda přišel jen %d z %d. Naraz jednoho do druhého."}, "next": "Další", "all": "Přehled"}
const BANG := {"name": "Třesk", "about": "Plní se tím, co tvůj tým ztratí. Plný smí použít jeden korýš a nikdo se proti němu nezapře.", "ready": "Nabito!"}
const MODULES := {
	"saw": "Druhý útok: 3 zranění sousedovi.",
	"harpoon": "Druhý útok: přitáhne až ze 3 polí v řadě.",
	"battery": "Celý tým má o krok víc.",
	"weight": "Nikdo ho neposune o víc než 1 pole.",
	"magnet": "Druhý útok: krade moduly ze zad.",
	"bubble": "Druhý útok: zavře soupeře do bubliny.",
	"hammer": "Druhý útok: odpálí souseda o 2 pole.",
	"torch": "Druhý útok: plamen na 2 pole v řadě.",
	"eel": "Druhý útok: výboj, který přeskakuje.",
	"mortar": "Druhý útok: přes skály přesně na 3 pole.",
	"plunger": "Druhý útok: přitáhne tě až o 2 pole k cíli.",
	"catapult": "Druhý útok: přehodí souseda za tebe.",
	"rocket": "Přeletí skály, korýše i propast.",
	"armor": "Pohltí první ránu, zblízka vrátí 1. Kdo do něj narazí, dostane 2. Pak je pryč.",
	"propeller": "Po útoku můžeš dojít zbylé kroky.",
	"speaker": "Kamarádi vedle něj dávají první ránu o 1 silnější.",
	"kit": "Šlápni a vrátí ti až 2 životy.",
	"brew": "Šlápni a máš hned o 2 kroky víc.",
	"glue": "Šlápni a jsi hned zapřený až do svého dalšího tahu. Chodit a útočit můžeš dál.",
	"espresso": "Šlápni a tvůj tým má o 2 body blíž k Třesku.",
}
const NO_CLAW := ["Prázdno", "Sem se nacvakne zbraň do klepeta."]
const CHARGER := "Kdo přijde o obě, prohrál."
const GROUND := {
	"rock": ["Skála", "Kdo do ní narazí, přijde o modul ze zad."],
	"abyss": ["Propast", "Kdo do ní spadne, je pryč."],
	"flow": ["Proud", "Na konci kola odnese o 1 pole všechno, co tu je."],
	"vent": ["Sopouch", "Když bublá, na konci kola odhodí všechny kolem o 2 pole."],
	"anemone": ["Sasanka", "Zastaví každého. Koho do ní strčíš, ten příští tah nikam nedojde."],
	"crate": ["Bedna", "Příští kolo spadne sem."],
	"boil": ["Vařící voda", "Kdo tu zůstane na konci kola, přijde o 2 životy."],
	"soon": ["Voda se ohřívá", "Příští kolo to tu začne vřít."],
	"hill": ["Hromada", "Kdo tu má na konci kola víc korýšů, dostane bod."],
	"exit": ["Přepážka", "Sem se musíš dostat."],
}

const MOTTO := "Urvi soupeři klepeto a pusť se s ním do něj."
const MENU := {"campaign": "Kampaň", "campaign_sub": "Reklamace na dně moře", "campaign_on": "Pokračovat: %s", "play": "Zápas", "play_sub": "proti kamarádům i počítači", "resume": "Pokračovat", "play_on": "%s · %d. kolo", "learn": "Naučit se hrát · 1. cvičení", "anew": "Nový zápas", "net": "Hra po síti", "help": "Nastavení a nápověda", "quit": "Ukončit", "lift": "Na zvedáku", "fresh": "Verze %s je venku", "fresh_sub": "Stáhnout z GitHubu"}
const PICK := {"crowd": "Soupeře si vybereš dál", "versus": ["Dva hráči u jednoho počítače", "Ty proti počítači · lehký", "Ty proti počítači · střední", "Ty proti počítači · těžký"], "title": "Kterou hru?", "back": "Zpět", "tip": "Začni tady", "tip_next": "Teď tuhle", "against": "Druhý hráč", "side": "Hraješ za", "learn": "Základ", "wild": "Na divoko",
	"facts": ["3 na 3", "3 na 3", "3 na 3", "1 na 1", "2 až 4 hráči", "do 7 bodů", "do 4 bodů"]}
## Who holds the claws; index is the level of the computer + 2.
const DRIVERS := ["nikdo", "člověk", "počítač: lehký", "počítač: střední", "počítač: těžký"]
const NET := {"title": "Hra po síti", "host_title": "Založit hru", "host_about": "Ostatní se připojí k tobě. Hru, dno a kola vybíráš ty.", "host": "Založit",
	"join_title": "Připojit se", "join_about": "Hra v okolí se tu ukáže sama.", "by_hand": "Není tu? Opiš adresu od toho, kdo hru založil:", "join": "Připojit",
	"vpn": "Jste každý jinde? Zapněte si všichni stejnou VPN, třeba Hamachi, ZeroTier nebo Tailscale. Hra ji pak bere jako domácí síť.",
	"looking": "Hledám hry v okolí…", "around": "Hry v okolí, stačí {kliknout|vybrat}:",
	"address": "Tvoje adresa", "address_about": "Pošli ji ostatním. {Kliknutím|Tlačítkem [pad:a]} se zkopíruje.", "copied": "Zkopírováno, pošli ji dál.", "offline": "Tenhle počítač není v žádné síti.",
	"crowd": "Kdo je tady", "you": "Ty", "friend": "Kamarád %d", "boss": "Hostitel", "hint": "{Šipkami|Pomocí [pad:lb] / [pad:rb]} vyměň svoje korýše i moduly. O ostatní se starají ostatní.", "free": "volné místo", "pick": "Vybrat hru",
	"calling": "Volám…", "calling_about": "Když to trvá dlouho, zkontroluj adresu a jestli hru nestopnul firewall.",
	"inside": "Jsi uvnitř", "inside_about": "Čeká se, až hostitel vybere hru.",
	"nobody": "Na téhle adrese nikdo neodpovídá.", "lost": "Spojení se přerušilo.", "address_bad": "Tohle není adresa. Vypadá třeba takhle: 25.10.20.30",
	"version": "Každý máte jinou verzi hry.", "busy": "Tam už se hraje. Zkus to po zápase.", "full": "Tam už je plno.", "fault": "Hry se rozešly, zápas nejde dohrát.", "port": "Hru nejde založit. Neběží už na tomhle počítači jedna?",
	"wait": "Vybírá hostitel", "again": "Čeká se na hostitele", "yours": "Jsi na tahu", "plays": "Hraje kamarád", "plays_sub": "Teď je klepeto u něj.", "gone": "Kamarád odešel, hraje za něj počítač.",
	"dropped": "Kamarádovi vypadlo spojení", "back": "Kamarád je zpátky", "awaited": "Čeká se na kamaráda", "awaited_sub": "Vrátí se přes Hru po síti.", "awaited_for": "Počítač to vezme za %d s.", "stand_in": "Ať hraje počítač",
	"rejoin": "Vrátit se do hry", "reopen": "Otevřít znovu", "reopen_sub": "%s, %d. kolo", "returning": "Volám zpátky…", "returning_about": "Spojení vypadlo. Hostitel ti chvíli drží místo, zkouším to pořád dokola.",
	"closed": "Hostitel zápas zavřel. Až ho znovu otevře, můžeš se vrátit.", "left": "Hostitel hru ukončil."}
const NETS := {"home": "domácí síť", "hamachi": "Hamachi", "zerotier": "ZeroTier", "tailscale": "Tailscale", "radmin": "Radmin VPN"}
const GAMES := [
	["První hra", "Dojdi, prašť, urvi, nacvakni."],
	["Druhá hra", "Navíc bedny. Kdo neútočil, zapře se."],
	["Volná hra", "Devět korýšů, šestnáct modulů, čtyři dna a Třesk."],
	["Souboj", "Jeden na jednoho. Dva útoky za tah a plné kapsy."],
	["Poslední krab", "Dva až čtyři hráči, každý za sebe. A voda se vaří."],
	["Šrotovné", "Body za všechno, co urveš. Bedny padají každé kolo."],
	["Král hromady", "Drž střed hřiště. Kdo tam stojí, ten vládne."],
]
const BATTLE := {"end": "Konec tahu", "sure": "Ještě jednou", "turn": "Hrají %s", "round": "Kolo %d z %d", "points": ["akčních bodů", "akční bod", "akční body"], "far": "Tam nedosáhneš", "near": "Moc blízko, poodstup", "line": "Jen v přímé řadě", "blocked": "Něco je v cestě", "done": "Už útočil",
	"held": "Drží!", "torn": "Urváno!", "out": "Vyřazen", "fall": "Do propasti", "broken": "Nabíječka v háji", "lost": "Pryč", "soon": "příští kolo", "chain": "Řetěz ×%d", "vent": "bouchne!", "stuck": "Přilepen!", "burst": "Bum!", "again": "Znovu!", "spin": "A mizíme!", "espresso": "+%d do Třesku", "swap": "Vyměnit", "brew": ["+%d kroků", "+%d krok", "+%d kroky"], "glue": "Přilepeno!", "empty": "Hotovo?",
	"steps": ["%d kroků", "%d krok", "%d kroky"], "hits": ["%d útoků", "%d útok", "%d útoky"], "wasted": ["%d kroků propadne", "%d krok propadne", "%d kroky propadnou"], "rest": ["zbude %d", "zbude %d", "zbudou %d"], "other": "další cíl (%d/%d)", "side": "směr", "choose": "vybrat směr", "yes": "potvrdit", "no": "zrušit", "aim": "klikni: potvrdit · pravé tlačítko: zrušit", "can_hit": "Ještě může útočit: %s", "can_walk": "Ještě může jít: %s", "nobody": "Nikdo není na dosah", "target": "cíl",
	"boss": "Vedoucí", "pocket": "Z kapsy!", "belt": "v kapse", "no_belt": "kapsa prázdná", "exit": "Podáno!", "boil": "Voda vře!", "thinks": "Hraje počítač", "plans": "Přemýšlí, kam s klepetem."}
## What a player should do, over the board.
## What the marks on the upper sign mean.
const LEGEND := {"rounds": "Ještě %d kol do konce, pak rozhodnou zbylé životy.", "last": "Poslední kolo. Rozhodnou zbylé životy.", "score": "Čísla jsou body. Vyhrává %d.", "chargers": "Blesky jsou nabíječky, které ještě stojí. Kdo přijde o obě, prohrál."}
const GOALS := {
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
		["Hej! Kdo to byl?!", "Josefe, ty saháš na kotvu?"],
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
const FINDS := {"title": "Nálezy", "count": "%d z %d", "link": "Nálezy %d z %d", "pop": "Nález %d z %d!", "back": "Zpět", "unknown": "Ještě nenalezeno", "hint": "V útesu kolem hřiště se občas něco hýbe."}
const PAUSE := {"steam_native": "Steam Input · vlastní přiřazení", "steam_unbound": "Nepřiřazeno", "steam_legacy": "Steam emuluje Xbox. Znaky označují virtuální výstupy; vlastní přiřazení ověř ve Steamu.", "steam_first": "První útok", "steam_second": "Druhý útok", "steam_reset": "Celé hřiště", "steam_up": "Nahoru", "steam_down": "Dolů", "steam_left": "Vlevo", "steam_right": "Vpravo", "percent": "%d %%", "title": "Pauza", "help": "Nastavení a nápověda", "back": "Zpět do hry", "done": "Hotovo", "leave": "Opustit zápas", "leave_drill": "Zpět na cvičiště", "leave_host": "Zůstane uložený, znovu ho otevřeš v Hře po síti", "leave_guest": "Vrátit se můžeš, dokud se hraje", "leave_kept": "Zůstane uložený, dohraješ ho později",
	"tabs": ["Hra", "Ovládání", "Ovladač", "Pravidla", "Grafika"], "goal": "Teď jde o tohle", "keyboard": "Klávesnice a myš",
	"outputs": ["Stereo", "Sluchátka 3D", "Domácí kino"],
	"names": {"output": "Zvukový výstup", "language": "Jazyk / Language", "music": "Hudba", "sound": "Zvuky", "tempo": "Rychlost", "voice": "Palubní počítač", "comics": "Komiks", "large": "Text v zápase", "calm": "Pohyb obrazu", "updates": "Nové verze",
		"pad": "Značky tlačítek", "ends": "Konec tahu", "buzz": "Vibrace", "swift": "Rychlost kamery", "dead": "Mrtvá zóna", "flipped": "Přiblížení"},
	"states": {"voice": ["mluví", "mlčí"], "comics": ["kreslí a žvaní", "vypnutý"], "large": ["větší", "běžný"], "calm": ["klidný", "plný"], "updates": ["hlídá", "nehlídá"], "flipped": ["obráceně", "nahoru blíž"]},
	"abouts": {"output": "Sluchátka 3D používají prostorový mix IEM. Domácí kino zachová hudbu vpředu a přidá prostorové odrazy. Bez vícekanálového výstupu zůstane stereo.", "language": "Celá hra se přepne hned.", "music": "Hudba v menu i v zápase.", "sound": "Rány, moře a tlačítka.", "tempo": "Jak rychle se odehraje, co kdo udělá. Na přemýšlení máš času, kolik chceš.", "voice": "Suché poznámky lodi nad hřištěm.", "comics": "Kresby při ráně a hlášky v bublinách.", "large": "Karty, čísla a nápověda přes hřiště budou o pětinu větší. Hodí se na malé obrazovce i na gauči.", "calm": "Bez otřesů, houpání kamery, zpomalených záběrů a blikání.", "updates": "Hra se při spuštění podívá, jestli na GitHubu není novější. Nic víc neposílá.",
		"pad": "Automaticky podle ovladače. Pokud značky nesedí, vyber rozložení ručně. Nativní Steam Input používá přímo přiřazení akcí.", "ends": "Podržením se tah neukončí omylem. Dva stisky jsou pohodlnější, když se tlačítko drží špatně.", "buzz": "Rány, nárazy a pády ucítíš v ruce.", "swift": "Jak rychle pravá páčka otáčí a přibližuje.", "dead": "Jede kamera sama? Přidej, páčka je ošoupaná.", "flipped": "Kam se pravou páčkou přibližuje: nahoru, nebo dolů."},
	"version": "Verze %s", "hold": "Podrž…", "layout": "Rozložení", "ends": ["podržením", "dvěma stisky"], "buzzes": ["vypnuté", "jemné", "plné"], "lost": "Ovladač se odpojil", "lost_about": "Připoj ho a jeď dál, nebo pokračuj myší a klávesnicí.", "marks": ["Automaticky", "Xbox", "DualShock 4", "DualSense", "Switch Pro", "Steam Deck", "Univerzální"],
	"pad": "Ovladač", "pad_try": "Zmáčkni cokoliv a rozsvítí se to.", "pad_none": "žádný není připojený"}
const PICTURE := {"title": "Grafika", "own": "Vlastní", "on": "zapnuto", "off": "vypnuto", "speed": "snímků za sekundu", "reset": "Vrátit výchozí",
	"names": {"window": "Zobrazení", "vsync": "Synchronizace (VSync)", "fps": "Nejvíc snímků za sekundu", "preset": "Kvalita", "scale": "Rozlišení scény", "edges": "Vyhlazení hran", "shadows": "Stíny", "ao": "Stíny v koutech", "glow": "Záře", "blur": "Rozostření dálky", "fans": "Fanoušci na útesu"},
	"window": ["V okně", "Bez okrajů", "Celá obrazovka"], "fps": ["Bez omezení", "30", "60", "120", "144"], "preset": ["Nízká", "Střední", "Vysoká", "Nejvyšší"],
	"scale": ["Automaticky", "100 %", "85 %", "70 %", "55 %"], "edges": ["Vypnuté", "2×", "4×", "8×"], "shadows": ["Vypnuté", "Hrubé", "Jemné", "Nejjemnější"], "vsync": "", "ao": "", "glow": "", "blur": "", "fans": ""}
const HELP := [
	["Tah", "Každý korýš má svoje akční body: 3 na kroky (Stejnonožec 2) a 1 na útok. V souboji útočí dvakrát. Po posledním útoku končí, zbylé kroky propadnou. Dojít je smí jen ten, kdo má lodní vrtuli."],
	["Urvání", "Rána za 2 a víc bere klepeto, náraz do skály nebo korýše bere záda. Urvaný modul ránu ztlumí: ubere jen 1 život."],
	["Moduly", "Šlápni na modul a je tvůj. Máš plno? {Klikni na svého korýše|Potvrď na svém korýši tlačítkem [pad:a]} a vyměň ho. Bílé zásoby pomůžou hned."],
	["Zapření", "Kdo v tahu neútočil, zapře se: nikdo ho neposune a rána ho bolí o 1 méně. Platí od druhé hry."],
	["Třesk", "Každá ztráta tvůj tým rozzlobí. Plný ukazatel vystřelí jeden korýš a zapření proti němu nepomůže. Od volné hry."],
	["Výhra", "Vyřaď tři korýše, nebo znič obě nabíječky. Po dvanácti kolech rozhodnou zbylé životy. Jiné hry mají svůj cíl napsaný nahoře."],
]
const KEYS := [["1  2  3", "dva útoky a Třesk"], ["Tab", "další korýš"], ["Mezerník", "konec tahu"], ["Z", "krok zpět"], ["Q  E", "otočit kameru"], ["Kolečko", "přiblížit ke kurzoru"], ["W A S D", "posunout, i pravým tlačítkem"], ["C", "celé hřiště"], ["F11", "celá obrazovka"], ["Šipky  Enter", "nabídky bez myši, Q a E mění volbu"]]
## The same for a gamepad; the names of buttons are those of Glyph.
const KEYS_PAD := [["ls  dpad", "vybrat pole"], ["a", "jít, udeřit, vyměnit"], ["b", "zrušit, krok zpět"], ["x  y", "dva útoky"], ["rt", "Třesk"], ["lb  rb", "další korýš"], ["view", "konec tahu"], ["rs", "kamera, stisk: celé hřiště"], ["lt", "poradit, další rada"], ["menu", "pauza"]]
## The page with the outline: what a button does in a match, and in the menus.
const PAD_MAP := {"lt": ["poradit, další rada", ""], "lb": ["předchozí korýš", "v menu: měnit volbu"], "ls": ["vybrat pole", "v menu: výběr"], "dpad": ["vybrat pole", "v menu: výběr"],
	"rt": ["Třesk", ""], "rb": ["další korýš", "v menu: měnit volbu"], "y  x": ["dva útoky", "znovu: další cíl"], "b": ["zrušit, krok zpět", "v menu: zpět"], "a": ["jít, udeřit, vyměnit", "v menu: potvrdit"],
	"rs": ["otočit a přiblížit", "stisk: celé hřiště"], "view": ["konec tahu", ""], "menu": ["pauza", "v menu: hlavní tlačítko"]}

## [title, one sentence, what the player does to move on]
const LESSONS := [
	[
		["Jdi", "{Klikni na|Vyber pomocí [pad:move]} svítící pole{.| a potvrď tlačítkem [pad:a].}", "move"],
		["Prašť", "Dojdi k soupeři a {klikni na něj|vyber ho a potvrď [pad:a]}. Napřed uvidíš, co se stane.", "attack"],
		["Urvi", "Humr rve klepeta. Kreveta a krab srážejí věci ze zad: strč soupeře do skály.", "read"],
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
	"out": {"any": ["Mámo, já chci domů!", "Nekoukejte, jsem nahatý!", "To byl služební krunýř!", "Volejte pojišťovnu!", "Já tu byl stejně jen na záskok.", "Dejte vědět, jak to dopadlo!"],
		"lobster": ["Ale do vařící vody nejdu!"], "hermit": ["Ta plechovka byla v nájmu!"], "shrimp": ["Prásk… a byl jsem to já."], "crab": ["Odcházím. Bokem, ale odcházím."], "boxer": ["Ručník! Kdo hodil ručník?"], "fiddler": ["Přídavek nebude."], "crayfish": ["Odcházím. Pozpátku, ať na vás vidím."], "isopod": ["Odcházím. Ani jste mě neobjali."], "spiny": ["Ztrácím signál!"]},
	"fall": {"any": ["Je tu nějak hluboko…", "Tohle nebylo na mapěěě!", "Pošlu pohled!"]},
	"tear": {"any": ["Hele! To bylo přišroubované!", "Vrať to, mám na to účtenku!", "To byl dárek od babičky!", "Ještě to bylo na splátky!", "Au. A zase au."],
		"lobster": ["Moje levá pravá!"], "crab": ["Bez toho nenaberu ani písek!"], "shrimp": ["Zloději!"], "hermit": ["Mně taky? Já mám jen plechovku!"], "boxer": ["Pod pás!"], "fiddler": ["Kdo mi vypnul basy?"], "crayfish": ["Kdo mi couvl do klepeta?"], "isopod": ["Čím mám teď objímat?"], "spiny": ["A zrovna jsem jedno klepeto měla!"]},
	"snap": {"any": ["Sedí jak ulité!", "Kdo to najde, toho to je.", "Ještě teplé.", "Přesně moje velikost.", "Děkuji, nemusíte balit."],
		"lobster": ["Konečně pořádný příbor."], "crab": ["To uvezu. To uvezu taky."], "shrimp": ["Teď to teprve bude rána!"], "hermit": ["Do plechovky se vejde všechno."], "boxer": ["Vyšší váhová kategorie!"], "fiddler": ["Konečně pořádný nástroj."], "crayfish": ["Tohle odtáhnu. Tohle taky."], "isopod": ["Zmáčknu to a uvidíme."], "spiny": ["Konečně klepeto! Skoro."]},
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
	"turn": {"any": ["Tak kdo z koho?", "Mám hlad a harpunu.", "Kdo si hraje s ohněm, má uvařeno.", "Dneska cítím, že někomu něco urvu.", "Zub za zub, klepeto za klepeto."],
		"lobster": ["Nabroušeno."], "crab": ["Z cesty, široký náklad!"], "shrimp": ["Zacpěte si uši."], "hermit": ["Já bych radši zůstal doma. Aha, já jsem doma."], "boxer": ["Pravačka, levačka, prosím frontu."], "fiddler": ["A teď přijde refrén!"], "crayfish": ["Píp. Píp. Píp."], "isopod": ["Kdo chce obejmout?"], "spiny": ["Dva kroky odstup, prosím."]},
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
	"boil": ["Teplota vody: polévka.", "Prosíme humry, aby zachovali klid."],
	"scald": ["Někdo se právě vaří. Doporučuji koření."],
	"join": ["Dorazila posila. Neohlášená, jako vždy.", "Další zákazník ve frontě."],
	"refit": ["Náhradní díl vyndán z kapsy. Chytré."],
	"furious": ["Posádka je naštvaná. Třesk nabitý.", "Tlak v kotli: dost."],
	"hurt": ["Zásah."],
}
## While the game starts and while a match is being built. `lines` belong under the passes: "any" is for whoever has none of their own.
const LOADING := {"start": "Fotíme posádku na průkazy…", "secret": "CENZUROVÁNO", "going": "Ponor na místo",
	"lines": {"any": ["Prosíme, neusmívat se.", "Platí do vylovení.", "Podoba čistě náhodná."],
		"crab": ["Zepředu to nejde. Umí jen bokem.", "Druh průkazu: řidičský, bagr."], "lobster": ["Klepeta prosím mimo záběr.", "Alergie: vroucí voda."],
		"shrimp": ["Prasklo sklo. Fotíme znovu.", "Zvláštní znamení: rány."], "hermit": ["Trvalé bydliště: na zádech.", "Sundejte prosím plechovku. Ne?"],
		"boxer": ["Fotograf je zpátky za týden.", "Vidí nás. Všechny. Najednou."], "fiddler": ["Mával. Zase rozmazaný.", "Oči se nevešly do rámečku."], "crayfish": ["Sladkovodní. Vodu si nosí s sebou.", "Přišel poslední. Tvrdí, že couval první."], "isopod": ["Pět let nejedl. Prý není co slavit.", "Přišel nás obejmout. Fotograf leží."], "spiny": ["Tykadla se nevešla. Zbytek taky ne.", "Chytá sedmdesát stanic. A všechny soupeře."], "giant": ["Nevejde se do záběru."], "toy": ["Ztráty a nálezy. Nekoukat."],
		"saw": ["Příruční zavazadlo."], "harpoon": ["Prodlužovací kabel na ryby."], "battery": ["Nabito. Prosím nelízat."], "weight": ["Od pondělí cvičíme."],
		"magnet": ["Smazal nám kartu do foťáku."], "bubble": ["Hračka od tří let."], "hammer": ["Na jemnou mechaniku."], "torch": ["Pod vodou hoří. Neptejte se."],
		"eel": ["Přívod 230 V, rodokmen přiložen."], "mortar": ["Pošta. Doručujeme shora."], "catapult": ["Kdo si na to sedl?"], "plunger": ["Použitý jen jednou. Víc neříkej."], "rocket": ["Sedět se s tím nedá."], "armor": ["Jednorázové. Doslova."], "propeller": ["Vyfotit se nechala. Pak ujela."], "speaker": ["Sousedi si stěžovali. Už ne."],
		"kit": ["Prošlé jen trochu."], "brew": ["Dává ploutve."], "glue": ["Průkaz nejde odlepit od stolu."], "espresso": ["Spánek je pro ryby."],
		"reef": ["Slunný byt, tekoucí voda všude."], "vents": ["Byt s podlahovým topením."], "garden": ["Přilnavé sousedství."], "wreck": ["Nutná menší rekonstrukce."]},
	"dive": ["Jsme tam? A teď?", "Kdo měl poslední klíče od ponorky?", "Pásy nemáme. Krunýř musí stačit.", "Jen si odskočím. Bokem.", "Vypnul jsem doma troubu?", "Návod jsem četl. Obrázky byly hezké.",
		"Reklamace přijímáme jen písemně.", "Kdo nemá klepeto, ať zvedne klepeto.", "Hlavně se tvařte draze.", "Tlak v uších? To je tlak na výkon."]}
const CHAINS := {4: "Dvojitý servis!", 6: "Generálka zdarma!", 8: "VÝPRODEJ NÁHRADNÍCH DÍLŮ!"}
