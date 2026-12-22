class_name Words
## Every Czech sentence of the game in one table, so that another language can be added next to it.

const SIDES := ["žlutí", "modří"]
const NAMES := {"crab": "Krab", "shrimp": "Kreveta", "lobster": "Humr", "hermit": "Poustevníček", "boxer": "Strašek", "charger": "Nabíječka",
	"saw": "Motorová pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "rocket": "Raketový zadeček", "armor": "Reaktivní pancíř"}
const SHORT := {"saw": "Pila", "harpoon": "Harpuna", "battery": "Baterie", "weight": "Závaží",
	"magnet": "Magnet", "bubble": "Bublinomet", "rocket": "Raketa", "armor": "Pancíř"}
const NICKS := {"crab": "Bagr", "shrimp": "Prásk", "lobster": "Kudla", "hermit": "Plechovka", "boxer": "Boxer"}
const CARDS := {"hermit": "Poustevník"}      # where the full name would have to shrink too much
const TRAITS := {"hermit": "Plechovka: první rána v kole mu ubere o 1 méně."}
const STATES := {"bubbled": "V bublině: kdo do něj strčí, pošle ho až k nárazu.", "stuck": "Přilepený: tenhle tah nikam nedojde, ale útočit může."}
const BIOMES := {
	"reef": ["Útes", "Mořský proud a propasti."],
	"vents": ["Sopouchy", "Každé druhé kolo to bouchne. Nestůj vedle!"],
	"garden": ["Sasanky", "Koho do nich strčíš, ten se přilepí."],
	"wreck": ["Vrakoviště", "Hodně zdí a víc modulů na zemi."],
}
const CREW := {"title": "Postav posádku", "hint": "Šipkami vyměň korýše i modul.", "fight": "Do boje", "shuffle": "Zamíchat", "back": "Zpět"}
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
}
const MODULES := {
	"saw": "Druhý útok: 3 zranění sousedovi.",
	"harpoon": "Druhý útok: do 3 polí přitáhne.",
	"battery": "Celý tým má o krok víc.",
	"weight": "Nikdo ho neposune o víc než 1 pole.",
	"magnet": "Druhý útok: krade moduly ze zad.",
	"bubble": "Druhý útok: zavře soupeře do bubliny.",
	"rocket": "Přeletí skály, korýše i propast.",
	"armor": "Kdo do něj narazí, dostane 2. Pak je pryč.",
}
const NO_CLAW := ["Prázdno", "Sem se nacvakne pila nebo harpuna."]
const CHARGER := "Kdo přijde o obě, prohrál."
const GROUND := {
	"rock": ["Skála", "Kdo do ní narazí, přijde o modul ze zad."],
	"abyss": ["Propast", "Kdo do ní spadne, je pryč."],
	"flow": ["Proud", "Na konci kola odnese o 1 pole všechno, co tu je."],
	"vent": ["Sopouch", "Když bublá, na konci kola odhodí všechny kolem o 2 pole."],
	"anemone": ["Sasanka", "Zastaví každého. Koho do ní strčíš, ten příští tah nikam nedojde."],
	"crate": ["Bedna", "Příští kolo sem spadne modul."],
}

const TITLE := ["CLAWSH", "OF THE SEABORGS"]
const MOTTO := "Urvi soupeři klepeto a pusť se s ním do něj."
const MENU := {"play": "Zápas pro dva", "play_sub": "u jednoho počítače", "help": "Nastavení a nápověda", "quit": "Ukončit", "lift": "Na zvedáku"}
const PICK := {"title": "Kterou hru?", "back": "Zpět", "tip": "Začni tady", "tip_next": "Teď tuhle"}
const GAMES := [
	["První hra", "Dojdi, prašť, urvi, nacvakni."],
	["Druhá hra", "Navíc padají bedny a kdo neútočil, zapře se."],
	["Volná hra", "Pět korýšů, osm modulů, čtyři dna. Vyber si."],
]
const BATTLE := {"end": "Konec tahu", "turn": "Hrají %s", "round": "Kolo %d z %d", "steps": ["kroků", "krok", "kroky"], "far": "Tam nedosáhneš", "done": "Už útočil",
	"held": "Drží!", "torn": "Urváno!", "out": "Vyřazen", "fall": "Do propasti", "broken": "Nabíječka v háji", "lost": "Pryč", "soon": "příští kolo", "chain": "Řetěz ×%d", "vent": "bouchne!", "stuck": "Přilepen!", "burst": "Bum!", "again": "Znovu!", "swap": "Vyměnit", "empty": "Hotovo?"}
const RESULT := {"won": "Vyhráli %s", "draw": "Remíza", "again": "Odveta", "menu": "Menu", "torn": "urvané moduly", "rounds": "kol", "chain": "nejdelší řetěz",
	"team": "Soupeři utekli bez krunýře.", "chargers": "Soupeřům došla šťáva, obě nabíječky jsou pryč.", "limit": "Došla kola, rozhodly zbylé životy.", "even": "Dno je zatím neutrální."}
const PAUSE := {"title": "Pauza", "help": "Jak na to", "back": "Zpět do hry", "done": "Hotovo", "leave": "Opustit zápas", "leave_sub": "Rozehraný zápas se neuloží",
	"music": "Hudba", "sound": "Zvuky", "tempo": "Rychlost", "voice": "Palubní počítač", "on": "mluví", "off": "mlčí"}
const HELP := [
	["Tah", "Každý tvůj korýš dojde až 3 pole a pak jednou zaútočí. Dokud neútočil, můžeš krok vrátit."],
	["Urvání", "Rána za 2 a víc bere klepeto, náraz do skály nebo korýše bere záda. Urvaný modul ránu ztlumí: ubere jen 1 život."],
	["Moduly", "Modul na zemi seber tím, že na něj šlápneš. Máš plno? Klikni na svého korýše a vyměň ho."],
	["Zapření", "Kdo v tahu neútočil, zapře se: nikdo ho neposune a rána ho bolí o 1 méně. Platí od druhé hry."],
	["Výhra", "Vyřaď tři korýše, nebo znič obě nabíječky. Po dvanácti kolech rozhodnou zbylé životy."],
]
const KEYS := [["1  2", "útok"], ["Tab", "další korýš"], ["Mezerník", "konec tahu"], ["Z", "krok zpět"], ["Q  E", "otočit kameru"], ["Kolečko", "přiblížit"], ["C", "vystředit"], ["F11", "celá obrazovka"]]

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
		["Bedna", "Kde je stín, tam příští kolo spadne modul. Buď tam první!", "read"],
		["Zapření", "Kdo neútočil, zapře se. Neposuneš ho a rána ho bolí míň.", "turn"],
	],
	[
		["Kdo co umí", "Najeď myší na korýše nebo na pole a přečti si to.", "read"],
		["Tvoje posádka", "Každý umí něco jiného. Zkus je spojit do řetězu!", "attack"],
	],
]
const NEXT := "Další"
const SKIP := "Přeskočit"
const GOT_IT := "Jasně"

## The ship computer: at most one short sentence per action, the rarest thing first.
const COMPUTER := {
	"charger": ["Nabíječka odpojena. Faktura přijde poštou.", "Výpadek proudu. Zkuste to vypnout a zapnout."],
	"fall": ["Člen posádky opustil mapu.", "Propast hlásí nový přírůstek."],
	"out": ["Krunýř odložen. Prosím, nedívejte se.", "Posádka utíká bez kalhot."],
	"lost": ["Modul spadl do propasti. Reklamace zamítnuta."],
	"claw": ["Klepeto odpojeno. Záruka se na to nevztahuje.", "Pozor, volně létající klepeto.", "Chybí jedno klepeto. Zkontrolujte kapsy."],
	"back": ["Zádový modul uvolněn. Šroubek přebývá.", "Náklad se posunul. Hodně."],
	"burst": ["Pancíř zafungoval. Jednou."],
	"stuck": ["Člen posádky navázal vztah se sasankou."],
	"erupt": ["Podlahové topení zapnuto."],
	"bubble": ["Posádka zabalena do bublinkové fólie."],
	"attract": ["Magnet: co je tvoje, to je moje."],
	"snap": ["Nalezen neoriginální díl. Funguje líp.", "Cizí modul přijat. Heslo bylo 1234."],
	"crate": ["Zásilka doručena. Podpis není nutný."],
	"hurt": ["Zásah."],
}
const CHAINS := {4: "Dvojitý servis!", 6: "Generálka zdarma!", 8: "VÝPRODEJ NÁHRADNÍCH DÍLŮ!"}

static func count(number: int, forms: Array) -> String:
	return forms[1] if number == 1 else (forms[2] if number in [2, 3, 4] else forms[0])
