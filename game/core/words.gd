class_name Words
## Every Czech sentence of the game in one table, so that another language can be added next to it.

const SIDES := ["vrakaři", "hlubináři", "medúzáři", "řasnáči"]      # the factions; their signs are Ui.MARKS
const NAMES := {"crab": "Krab", "shrimp": "Kreveta", "lobster": "Humr", "hermit": "Poustevníček", "boxer": "Strašek", "charger": "Nabíječka",
	"saw": "Motorová pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "hammer": "Bourací kladivo", "torch": "Hořák", "eel": "Elektrický úhoř", "mortar": "Minomet", "rocket": "Raketový zadeček", "armor": "Reaktivní pancíř", "kit": "Krabička poslední záchrany", "brew": "Energeťák", "glue": "Vteřinové lepidlo"}
const SHORT := {"saw": "Pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "hammer": "Kladivo", "torch": "Hořák", "eel": "Úhoř", "mortar": "Minomet", "rocket": "Raketa", "armor": "Pancíř", "kit": "KPZ", "brew": "Energeťák", "glue": "Lepidlo"}
const NICKS := {"crab": "Bagr", "shrimp": "Prásk", "lobster": "Kudla", "hermit": "Plechovka", "boxer": "Boxer"}
const TRAITS := {"hermit": "Plechovka: první rána v kole mu ubere o 1 méně."}
const STATES := {"bubbled": "V bublině: kdo do něj strčí, pošle ho až k nárazu.", "stuck": "Přilepený: tenhle tah nikam nedojde, ale útočit může."}
const BIOMES := {
	"reef": ["Útes", "Mořský proud a propasti."],
	"vents": ["Sopouchy", "Každé druhé kolo to bouchne. Nestůj vedle!"],
	"garden": ["Sasanky", "Koho do nich strčíš, ten se přilepí."],
	"wreck": ["Vrakoviště", "Hodně zdí a víc modulů na zemi."],
}
const CREW := {"title": "Postav posádku", "solo": "Vyber si krunýř", "hint": "Šipkami vyměň korýše i modul. Kdo hraje, přepneš nahoře v panelu.", "worn": "na sobě", "pocket": "v kapse", "empty": "Tohle místo je volné. Tlačítkem nahoře někoho posaď.", "fight": "Do boje", "shuffle": "Zamíchat", "back": "Zpět"}
const ATTACKS := {
	"shove": ["Strk", "Souseda zraní za 1 a odstrčí do strany, kterou vybereš."],
	"blast": ["Prásk", "První v řadě do 3 polí odletí o 2. Samo to nezraní."],
	"snip": ["Cvak", "Souseda zraní za 2 a urve mu klepeto."],
	"saw": ["Pila", "Souseda zraní za 3 a urve mu klepeto."],
	"harpoon": ["Harpuna", "Do 3 polí zraní za 1 a přitáhne k tobě."],
	"roll": ["Kutálka", "Dovalí se až o 3 pole a odstrčí, do čeho narazí."],
	"punch": ["Raz dva", "Souseda zraní dvakrát za 1. Koho vyřadí, po tom útočí znovu."],
	"magnet": ["Magnet", "Do 3 polí sebere soupeři záda. Ležící modul přitáhne až ze 4."],
	"bubble": ["Bublina", "Do 3 polí zavře cíl do bubliny. Kdo do něj strčí, pošle ho až k nárazu."],
	"hammer": ["Kladivo", "Souseda zraní za 1 a odpálí ho rovně o 2 pole."],
	"torch": ["Hořák", "Plamen přes 2 pole: prvního zraní za 2, toho za ním za 1. I tvého!"],
	"eel": ["Výboj", "Do 2 polí zraní za 1 a přeskočí na všechny vedle cíle. I na tvoje!"],
	"mortar": ["Mina", "Přesně na 3 pole, i přes skály a mimo řadu, zraní za 2."],
	"plow": ["Buldozer", "Souseda zraní za 2 a hrne ho před sebou až o 4 pole."],
	"boom": ["Tsunami", "Všechny soupeře do 2 polí zraní za 1 a odhodí o 2."],
	"whirl": ["Mlýnek", "Všechny soupeře kolem sebe zraní za 3 a odhodí o 1."],
	"trade": ["Stěhování", "S kýmkoliv si vymění místo i moduly. Pak smí ještě chodit a útočit."],
	"uppercut": ["Zvedák", "Souseda zraní za 4 a odhodí o 3."],
}
const BANG := {"name": "Třesk", "about": "Plní se tím, co tvůj tým ztratí. Plný smí použít jeden korýš a nikdo se proti němu nezapře.", "ready": "Nabito!"}
const MODULES := {
	"saw": "Druhý útok: 3 zranění sousedovi.",
	"harpoon": "Druhý útok: do 3 polí přitáhne.",
	"battery": "Celý tým má o krok víc.",
	"weight": "Nikdo ho neposune o víc než 1 pole.",
	"magnet": "Druhý útok: krade moduly ze zad.",
	"bubble": "Druhý útok: zavře soupeře do bubliny.",
	"hammer": "Druhý útok: odpálí souseda o 2 pole.",
	"torch": "Druhý útok: plamen na 2 pole v řadě.",
	"eel": "Druhý útok: výboj, který přeskakuje.",
	"mortar": "Druhý útok: přes skály přesně na 3 pole.",
	"rocket": "Přeletí skály, korýše i propast.",
	"armor": "Pohltí první ránu, zblízka vrátí 1. Kdo do něj narazí, dostane 2. Pak je pryč.",
	"kit": "Šlápni a vrátí ti až 2 životy.",
	"brew": "Šlápni a máš hned o 2 kroky víc.",
	"glue": "Šlápni a jsi hned zapřený až do svého dalšího tahu. Chodit a útočit můžeš dál.",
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
const MENU := {"campaign": "Kampaň", "campaign_sub": "Reklamace na dně moře", "campaign_on": "Pokračovat: %s", "play": "Zápas", "play_sub": "proti kamarádům i počítači", "net": "Hra po síti", "help": "Nastavení a nápověda", "quit": "Ukončit", "lift": "Na zvedáku", "fresh": "Verze %s je venku", "fresh_sub": "Stáhnout z GitHubu"}
const PICK := {"title": "Kterou hru?", "back": "Zpět", "tip": "Začni tady", "tip_next": "Teď tuhle", "against": "Druhý hráč", "learn": "Základ", "wild": "Na divoko"}
## Who holds the claws; index is the level of the computer + 2.
const DRIVERS := ["nikdo", "člověk", "počítač: lehký", "počítač: střední", "počítač: těžký"]
const NET := {"title": "Hra po síti", "host_title": "Založit hru", "host_about": "Ostatní se připojí k tobě. Hru, dno a kola vybíráš ty.", "host": "Založit",
	"join_title": "Připojit se", "join_about": "Opiš adresu od toho, kdo hru založil.", "join": "Připojit",
	"vpn": "Jste každý jinde? Zapněte si všichni stejnou VPN, třeba Hamachi, ZeroTier nebo Tailscale. Hra ji pak bere jako domácí síť.",
	"looking": "Hledám hry v okolí…", "around": "Hry v okolí, stačí kliknout:",
	"address": "Tvoje adresa", "address_about": "Pošli ji ostatním. Kliknutím se zkopíruje.", "copied": "Zkopírováno, pošli ji dál.", "offline": "Tenhle počítač není v žádné síti.",
	"crowd": "Kdo je tady", "you": "Ty", "friend": "Kamarád %d", "boss": "Hostitel", "hint": "Šipkami vyměň svoje korýše i moduly. O ostatní se starají ostatní.", "free": "volné místo", "pick": "Vybrat hru",
	"calling": "Volám…", "calling_about": "Když to trvá dlouho, zkontroluj adresu a jestli hru nestopnul firewall.",
	"inside": "Jsi uvnitř", "inside_about": "Čeká se, až hostitel vybere hru.",
	"nobody": "Na téhle adrese nikdo neodpovídá.", "lost": "Spojení se přerušilo.", "address_bad": "Tohle není adresa. Vypadá třeba takhle: 25.10.20.30",
	"version": "Každý máte jinou verzi hry.", "busy": "Tam už se hraje. Zkus to po zápase.", "full": "Tam už je plno.", "fault": "Hry se rozešly, zápas nejde dohrát.", "port": "Hru nejde založit. Neběží už na tomhle počítači jedna?",
	"wait": "Vybírá hostitel", "again": "Čeká se na hostitele", "yours": "Jsi na tahu", "plays": "Hraje kamarád", "plays_sub": "Teď je klepeto u něj.", "gone": "Kamarád odešel, hraje za něj počítač."}
const NETS := {"home": "domácí síť", "hamachi": "Hamachi", "zerotier": "ZeroTier", "tailscale": "Tailscale", "radmin": "Radmin VPN"}
const GAMES := [
	["První hra", "Dojdi, prašť, urvi, nacvakni."],
	["Druhá hra", "Navíc bedny. Kdo neútočil, zapře se."],
	["Volná hra", "Pět korýšů, dvanáct modulů, čtyři dna a Třesk."],
	["Souboj", "Jeden na jednoho. Dva útoky za tah a plné kapsy."],
	["Poslední krab", "Dva až čtyři hráči, každý za sebe. A voda se vaří."],
	["Šrotovné", "Body za všechno, co urveš. Bedny padají každé kolo."],
	["Král hromady", "Drž střed hřiště. Kdo tam stojí, ten vládne."],
]
const BATTLE := {"end": "Konec tahu", "turn": "Hrají %s", "round": "Kolo %d z %d", "points": ["akčních bodů", "akční bod", "akční body"], "far": "Tam nedosáhneš", "done": "Už útočil",
	"held": "Drží!", "torn": "Urváno!", "out": "Vyřazen", "fall": "Do propasti", "broken": "Nabíječka v háji", "lost": "Pryč", "soon": "příští kolo", "chain": "Řetěz ×%d", "vent": "bouchne!", "stuck": "Přilepen!", "burst": "Bum!", "again": "Znovu!", "swap": "Vyměnit", "brew": ["+%d kroků", "+%d krok", "+%d kroky"], "glue": "Přilepeno!", "empty": "Hotovo?",
	"boss": "Vedoucí", "pocket": "Z kapsy!", "belt": "v kapse", "no_belt": "kapsa prázdná", "exit": "Podáno!", "boil": "Voda vře!", "thinks": "Hraje počítač", "plans": "Přemýšlí, kam s klepetem."}
## What a player should do, over the board.
const GOALS := {
	"score": "Urvaný modul 1 bod, vyřazený 2. Vyhrává %d.",
	"hill": "Kdo má na hromadě víc korýšů, bere v kole bod. Vyhrává %d.",
	"survive": "Vydrž do konce %d. kola.",
	"reach": "Dostaň někoho na zelené pole. Máš na to %d kol.",
	"boss": "Vyřaď vedoucího. Máš na to %d kol.",
	"last": "Poslední krab bere všechno. Od %d. kola vře voda od kraje.",
	"duel": "Jeden na jednoho. Za tah dva různé útoky.",
	"boil": "Vyřaď všechny. Od %d. kola vře voda od kraje.",
}
const RESULT := {"won": "Vyhráli %s", "draw": "Remíza", "again": "Odveta", "menu": "Menu", "torn": "urvané moduly", "rounds": ["kol", "kolo", "kola"], "chain": "nejdelší řetěz",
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
	"duck": {"name": "Gumová kachnička", "about": "Ztratila vanu. Vana je ráda.", "acts": [
		["Kvík."],
		["…", "Vím, kde máš vanu."],
		["Pfffffffff!", "Nafoukni mě. Prosím."]]},
}
const FINDS := {"title": "Nálezy", "count": "%d z %d", "link": "Nálezy %d z %d", "pop": "Nález %d z %d!", "back": "Zpět", "unknown": "Ještě nenalezeno", "hint": "V útesu kolem hřiště se občas něco hýbe."}
const PAUSE := {"title": "Pauza", "help": "Jak na to", "back": "Zpět do hry", "done": "Hotovo", "leave": "Opustit zápas", "leave_sub": "Rozehraný zápas se neuloží",
	"music": "Hudba", "sound": "Zvuky", "tempo": "Rychlost", "voice": "Palubní počítač", "on": "mluví", "off": "mlčí", "comics": "Komiks", "drawn": "kreslí a žvaní", "plain": "vypnutý",
	"updates": "Nové verze", "watch": "hlídá", "ignore": "nehlídá", "version": "Verze %s"}
const PICTURE := {"title": "Grafika", "open": "Grafika", "own": "Vlastní", "on": "zapnuto", "off": "vypnuto", "speed": "snímků za sekundu",
	"names": {"window": "Zobrazení", "vsync": "Synchronizace (VSync)", "fps": "Nejvíc snímků za sekundu", "preset": "Kvalita", "scale": "Rozlišení scény", "edges": "Vyhlazení hran", "shadows": "Stíny", "ao": "Stíny v koutech", "glow": "Záře", "blur": "Rozostření dálky"},
	"window": ["V okně", "Bez okrajů", "Celá obrazovka"], "fps": ["Bez omezení", "30", "60", "120", "144"], "preset": ["Nízká", "Střední", "Vysoká", "Nejvyšší"],
	"scale": ["Automaticky", "100 %", "85 %", "70 %", "55 %"], "edges": ["Vypnuté", "2×", "4×", "8×"], "shadows": ["Vypnuté", "Hrubé", "Jemné", "Nejjemnější"], "vsync": "", "ao": "", "glow": "", "blur": ""}
const HELP := [
	["Tah", "Každý korýš má svoje akční body: 3 na kroky a 1 na útok. Půjčit je nejde. Kdo zaútočí, končí: nevyužité kroky mu propadnou."],
	["Urvání", "Rána za 2 a víc bere klepeto, náraz do skály nebo korýše bere záda. Urvaný modul ránu ztlumí: ubere jen 1 život."],
	["Moduly", "Šlápni na modul a je tvůj. Máš plno? Klikni na svého korýše a vyměň ho. Bílé zásoby pomůžou hned."],
	["Zapření", "Kdo v tahu neútočil, zapře se: nikdo ho neposune a rána ho bolí o 1 méně. Platí od druhé hry."],
	["Třesk", "Každá ztráta tvůj tým rozzlobí. Plný ukazatel vystřelí jeden korýš a zapření proti němu nepomůže. Od volné hry."],
	["Výhra", "Vyřaď tři korýše, nebo znič obě nabíječky. Po dvanácti kolech rozhodnou zbylé životy. Jiné hry mají svůj cíl napsaný nahoře."],
]
const KEYS := [["1  2  3", "dva útoky a Třesk"], ["Tab", "další korýš"], ["Mezerník", "konec tahu"], ["Z", "krok zpět"], ["Q  E", "otočit kameru"], ["Kolečko", "přiblížit ke kurzoru"], ["W A S D", "posunout, i pravým tlačítkem"], ["C", "celé hřiště"], ["F11", "celá obrazovka"]]

## [title, one sentence, what the player does to move on]
const LESSONS := [
	[
		["Jdi", "Klikni na svítící pole.", "move"],
		["Prašť", "Dojdi k soupeři a klikni na něj. Napřed uvidíš, co se stane.", "attack"],
		["Urvi", "Humr rve klepeta. Kreveta a krab srážejí věci ze zad: strč soupeře do skály.", "read"],
		["Nacvakni", "Šlápni na modul na zemi a je tvůj.", "read"],
		["Konec tahu", "Hotovo? Pusť k myši soupeře.", "turn"],
	],
	[
		["Bedna", "Kde je stín, tam příští kolo spadne modul nebo krabička, která vrátí životy. Buď tam první!", "read"],
		["Zapření", "Kdo neútočil, zapře se. Neposuneš ho a rána ho bolí míň.", "turn"],
	],
	[
		["Kdo co umí", "Najeď myší na korýše nebo na pole a přečti si to.", "read"],
		["Třesk", "Každá ztráta tvůj tým rozzlobí. Až se ukazatel naplní, má jeden korýš svou největší ránu.", "read"],
		["Tvoje posádka", "Každý umí něco jiného. Zkus je spojit do řetězu!", "attack"],
	],
	[
		["Dva útoky", "Za tah smíš zaútočit dvakrát, pokaždé jinak. Kroky ti mezi tím nepropadnou.", "attack"],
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
const SHOUTS := {
	"tear": ["Křup!", "Rup!", "Urváno!", "Prásk a je to!", "Moje!"],
	"bump": ["Prásk!", "Bum!", "Duc!", "Křach!", "Bác!"],
	"out": ["Vyřízen!", "Bez krunýře!", "Šmytec!", "Padla!"],
	"fall": ["Žbluňk!", "Pápá!", "Hopla!"],
	"burst": ["Kabum!", "Řach!"],
	"charger": ["Bum!", "Zkrat!"],
}
## What makes them talk, the rarest first, and how often.
const CHATTY := [["out", 0.85], ["exit", 1.0], ["fall", 0.6], ["refit", 0.5], ["bubble", 0.6], ["stuck", 0.6], ["tear", 0.5], ["burst", 0.6], ["use", 0.45], ["snap", 0.35], ["bump", 0.35], ["scald", 0.8], ["held", 0.35], ["turn", 0.16]]
const QUIPS := {
	"out": {"any": ["Mámo, já chci domů!", "Nekoukejte, jsem nahatý!", "To byl služební krunýř!", "Volejte pojišťovnu!", "Já tu byl stejně jen na záskok.", "Dejte vědět, jak to dopadlo!"],
		"lobster": ["Ale do vařící vody nejdu!"], "hermit": ["Ta plechovka byla v nájmu!"], "shrimp": ["Prásk… a byl jsem to já."], "crab": ["Odcházím. Bokem, ale odcházím."], "boxer": ["Ručník! Kdo hodil ručník?"]},
	"fall": {"any": ["Je tu nějak hluboko…", "Tohle nebylo na mapěěě!", "Pošlu pohled!"]},
	"tear": {"any": ["Hele! To bylo přišroubované!", "Vrať to, mám na to účtenku!", "To byl dárek od babičky!", "Ještě to bylo na splátky!", "Au. A zase au."],
		"lobster": ["Moje levá pravá!"], "crab": ["Bez toho nenaberu ani písek!"], "shrimp": ["Zloději!"], "hermit": ["Mně taky? Já mám jen plechovku!"], "boxer": ["Pod pás!"]},
	"snap": {"any": ["Sedí jak ulité!", "Kdo to najde, toho to je.", "Ještě teplé.", "Přesně moje velikost.", "Děkuji, nemusíte balit."],
		"lobster": ["Konečně pořádný příbor."], "crab": ["To uvezu. To uvezu taky."], "shrimp": ["Teď to teprve bude rána!"], "hermit": ["Do plechovky se vejde všechno."], "boxer": ["Vyšší váhová kategorie!"]},
	"use": {"any": ["Prošlé? To je v moři všechno.", "Už zase cítím všech deset nohou.", "Příbalový leták jsem snědl taky.", "To bylo dobré. Je tam ještě jedna?"]},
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
		"lobster": ["Nabroušeno."], "crab": ["Z cesty, široký náklad!"], "shrimp": ["Zacpěte si uši."], "hermit": ["Já bych radši zůstal doma. Aha, já jsem doma."], "boxer": ["Pravačka, levačka, prosím frontu."]},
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
const CHAINS := {4: "Dvojitý servis!", 6: "Generálka zdarma!", 8: "VÝPRODEJ NÁHRADNÍCH DÍLŮ!"}

static func count(number: int, forms: Array) -> String:
	return forms[1] if number == 1 else (forms[2] if number in [2, 3, 4] else forms[0])

## The line under the round: what this match is about, "" when it is the usual one.
static func goal(b: Battle) -> String:
	if GOALS.has(b.mode) and b.goal == "crew": return GOALS[b.mode] % b.boil_from if b.mode == "last" else GOALS[b.mode]
	match b.goal:
		"score", "hill": return GOALS[b.goal] % b.target
		"survive", "reach", "boss": return GOALS[b.goal] % b.rounds
	return "" if b.boil_from == 0 else GOALS.boil % b.boil_from
