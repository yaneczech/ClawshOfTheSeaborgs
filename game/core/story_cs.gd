class_name StoryCs
## The campaign in Czech: a screw was missing, and somebody has to answer for it.

## Who speaks: [name, animal, side]; the ship has a face of its own.
const PEOPLE := {
	"ship": ["ZÁRUKA", "", 0],
	"crab": ["Bagr", "crab", 0], "shrimp": ["Prásk", "shrimp", 0], "lobster": ["Kudla", "lobster", 0], "hermit": ["Plechovka", "hermit", 0], "boxer": ["JUDr. Strašek", "boxer", 0], "fiddler": ["Maestro", "fiddler", 0], "crayfish": ["Couvák", "crayfish", 0], "isopod": ["Mazel", "isopod", 0], "spiny": ["Anténa", "spiny", 0],
	"porter": ["Vrátný Klepítko", "crab", 1], "keeper": ["Skladník Úlomek", "hermit", 1], "clerk": ["Paní z podatelny", "shrimp", 1], "guard": ["Dozorce fronty", "boxer", 1],
	"diner": ["Hladový referent", "lobster", 1], "cook": ["Šéfkuchař Bujón", "lobster", 1], "teacher": ["Paní učitelka", "crab", 1], "lawyer": ["JUDr. Strašek", "boxer", 1],
	"desk": ["Přepážka číslo 7", "crab", 1], "boss": ["Ing. Kanimiso, CSc.", "giant", 1],
}
const UI := {"title": "Reklamace", "go": "Do toho", "on": "Pokračovat", "afresh": "Od začátku", "later": "Změny platí, až začneš od začátku", "trade": "Vymění si místo: %s.", "off": "Kliknutím ho sundáš.", "put": "Klikni a nasadíš: %s.", "change": "Klikni a vyměníš za: %s.", "bare": "Ve skladu nic není. Co v misi urveš, to ti zůstane.", "hint_kind": "{Kliknutím|Výběrem} na korýše ho vyměníš. ", "replaces": "Nová mise nahradí rozehranou: %s.", "back": "Do menu", "again": "Začít znovu", "sure": "Opravdu smazat?", "crew": "Kdo jde", "stock": "Ve skladu", "none": "prázdno, náhradní díly urvi v misích", "perks": "Výhody", "foes": "Proti", "skip": "Přeskočit", "next": "Další", "click": "Klikni:", "more": "další replika", "whole": "dopsat větu", "onward": "pokračovat",
	"level": "Soupeř", "levels": ["lehký", "střední", "těžký", "pro děti"], "tier": "Patro −%d", "ground": "Přízemí", "joined": "%s jde s vámi", "claw": "klepeto", "backs": "záda", "pocket": "kapsa", "mercy": "Věrnostní sleva: posádka má víc životů.", "mercy_kids": "Pro děti: každý v posádce má o 2 životy víc.",
	"hint": "{Klikni na korýše nebo na modul|Najeď na korýše nebo na modul} a vyměň ho.", "over": "Případ uzavřen. Můžeš začít znovu a skončit jinak.", "perk": "Vyber si jednu výhodu", "last": "Co s reklamací?", "wait": "Napřed rozhodni o reklamaci.", "same": "vaše vlastní kopie"}
const PERKS := {
	"tank": ["Větší nádrž", "Každý má o život víc."],
	"coffee": ["Silné kafe", "V prvním kole máte všichni o krok víc."],
	"grip": ["Protiskluzové nohy", "Proud ani sopouch vás neposune. Sasanka vás zastaví, ale nepřilepí na další tah."],
	"crowbar": ["Páčidlo", "Zásah do soupeře silou už 1 urve jeho klepetní modul."],
	"spring": ["Pružiny", "Odhoz a přesun soupeře útokem mají o 1 pole delší dosah."],
	"tape": ["Lepicí páska", "Na začátku vlastního tahu ve 3., 6. a 9. kole vrátí každému zraněnému 1 život."],
	"pocket": ["Hluboké kapsy", "Každý unese v kapse jeden modul navíc."],
}
const RESULT := {"reach": "Formulář leží na přepážce. Dokonce správnou stranou nahoru.", "survive": "Polední pauza skončila. Vy ne.", "boss": "Vedoucí je momentálně mimo kancelář i mimo krunýř.", "lost": "Vaši žádost jsme pečlivě zvážili a pak vás vyhodili."}
const GOALS := {"chargers": "Znič obě nabíječky, nebo vyřaď všechny.", "strikes": "Jeden na jednoho. Za tah dva různé útoky.", "all": "Vyřaď všechny.", "boil": " Od %d. kola vře voda od kraje."}

## [title, what is going on]
const MISSIONS := {
	"gate": ["Vrátnice", "Bez občanky dál nesmíte. Občanku vydávají uvnitř."],
	"depot": ["Sklad dílů", "Šroubky vydávají jen proti jiným dílům. Nějaké si tedy sežeňte. Nejlépe z místních."],
	"mail": ["Podatelna", "Razítkovací stroje běží na dvě nabíječky. Bez proudu se razítkuje ručně, a to nikdo nechce."],
	"queue": ["Fronta na čísla", "Na řadu přijde ten, kdo stojí uprostřed. Všichni stojí uprostřed."],
	"lunch": ["Polední pauza", "Od dvanácti do jedné se neúřaduje. Jí se. A vy vypadáte výživně."],
	"canteen": ["Závodní jídelna", "Dnes je polévka z čerstvých stěžovatelů. Voda už se ohřívá."],
	"nursery": ["Podniková školka", "Pět roztomilých dětí a sasanky. Co by se mohlo pokazit."],
	"lawyer": ["Souboj s právníkem", "Doktor Strašek zastupuje firmu osobně, oběma rukama. Vyšlete jednoho."],
	"stamp": ["Přepážka číslo 7", "Stačí doručit formulář 27B na jednu ze dvou přepážek. Zavírají za osm kol."],
	"boss": ["Vedoucí oddělení", "Ing. Kanimiso řeší stížnosti osobně. Zatím si nikdo nestěžoval dvakrát."],
	"self": ["Záruční podmínky", "Loď má vlastní názor. A tři vaše kopie."],
}

const PROLOGUE := [
	["ship", "Dobré ráno. Jsem ZÁRUKA, váš palubní počítač. V krabici s lodí chyběl jeden šroubek M4."],
	["crab", "Jeden šroubek? Tak ho oželíme."],
	["ship", "Nelze. Podle bodu 14 máte právo na reklamaci. Podle bodu 15 i povinnost."],
	["shrimp", "A kam se s tím chodí?"],
	["ship", "Hlubina, a. s., oddělení reklamací. Úplně dole. Osm pater pod mořským dnem, úřední hodiny jednou za přílivu."],
	["crab", "Kvůli jednomu šroubku."],
	["ship", "Kvůli principu. Kurz nastaven. Prosím, připoutejte si klepeta."],
]
## Before the match, and after it when it is won.
const TALES := {
	"gate": [[
		["porter", "Stát! Občanku."],
		["crab", "Žádnou nemáme."],
		["porter", "Tu vám vydají na matrice. Ve třetím patře. Kam vás bez občanky nepustím."],
		["shrimp", "A co kdybychom prošli… bokem?"],
		["porter", "Bokem se tu chodí jen na služební cestu. Kolego! Máme tu dva bokem!"],
	], [
		["porter", "Tak jo. Tak jděte. Ale já vás neviděl, protože nemám oči. Kde mám oči?"],
		["lobster", "Pardon, vy tu stojíte frontu na reklamace? Já čekám od jara. Jmenuju se Kudla."],
		["crab", "Umíš něco?"],
		["lobster", "Stříhám všechno, co drží pohromadě."],
		["ship", "Humr přidán do posádky. Záruka se na něj nevztahuje."],
	]],
	"depot": [[
		["keeper", "Šroubek M4? Máme. Tři miliony kusů."],
		["shrimp", "Nám stačí jeden!"],
		["keeper", "Vydávám jen výměnou za staré díly. Šest bodů za kus, tady je ceník."],
		["lobster", "A kde ty staré díly vezmeme?"],
		["keeper", "To mě nezají… Proč se na mě tak díváte?"],
	], [
		["keeper", "Správně, šest bodů. Bohužel, výdej šroubků je od včerejška o patro níž."],
		["hermit", "Já tu dělám inventuru jedenáct let. Vezměte mě s sebou. Mám vlastní plechovku."],
		["ship", "Poustevníček přidán. Plechovka vedena jako příruční zavazadlo."],
	]],
	"mail": [[
		["clerk", "Formulář 27A?"],
		["crab", "Nemáme."],
		["clerk", "Tak ho pošlete poštou. Pošta je tady. Dneska nepřijímáme."],
		["shrimp", "A co přijímáte?"],
		["clerk", "Jen elektřinu. Dvě nabíječky, na ty mi nesahejte, na těch stojí celý úřad!"],
		["lobster", "Celý úřad, říkáte."],
	], [
		["clerk", "Tma. Konečně tma. Víte, jak dlouho jsem neměla dovolenou?"],
		["hermit", "Halo? Já se tu před jedenácti lety poslal doporučeně. Nemohli byste mě vyzvednout?"],
		["ship", "Zásilka přijata. Obsah: jeden poustevníček, mírně promáčklý."],
	]],
	"queue": [[
		["guard", "Lístek s číslem si vezměte uprostřed místnosti."],
		["crab", "Tam se perou."],
		["guard", "To je fronta. Pere se od nejnižšího čísla."],
		["ship", "Upozornění: podlahové topení v čekárně je v provozu. Občas až moc."],
	], [
		["crab", "Máme číslo! Čtyři miliony dvě stě."],
		["guard", "A teď volám číslo… devět."],
		["shrimp", "Co když ho otočíme vzhůru nohama?"],
		["guard", "Tohle tu ještě nikdo nezkusil. Běžte dál, než si to rozmyslím."],
		["crayfish", "Vezměte mě s sebou. Já jsem sladkovodní. Přišel jsem to reklamovat v pondělí a voda mi dochází."],
	]],
	"lunch": [[
		["ship", "Je dvanáct hodin. Polední pauza. Doporučuji nevonět."],
		["diner", "Promiňte, vy jste denní menu?"],
		["lobster", "Ne! My jsme stěžovatelé!"],
		["diner", "Ještě lepší. Ti bývají dobře proleželí."],
		["ship", "Vydržte šest kol. Potom se zase úřaduje a jíst zákazníky je proti předpisům."],
	], [
		["diner", "Jedna hodina. Škoda. Tak co pro vás mohu udělat?"],
		["crab", "Šroubek."],
		["diner", "Právní oddělení, o dvě patra níž. Vlevo je zkratka přes jídelnu, vpravo přes školku."],
		["lobster", "Přes jídelnu nejdu."],
		["ship", "Zaznamenávám první rozumnou větu dne."],
		["fiddler", "A já jdu s vámi. Hraju tu k obědu dvanáct let a tleskat si musím sám."],
	]],
	"canteen": [[
		["cook", "Aaa, čerstvá zelenina!"],
		["lobster", "Říkal jsem, že přes jídelnu nejdu."],
		["cook", "Jen si vlezte doprostřed hrnce, tam je nejpříjemněji. Od třetího kola to pustím od kraje."],
		["hermit", "Já jsem v plechovce. Počítá se to jako konzerva?"],
		["cook", "Počítá se to jako příloha."],
	], [
		["cook", "Takhle mi polévku ještě nikdo nevrátil."],
		["shrimp", "Chtělo to sůl."],
		["ship", "Teplota posádky: al dente. Pokračujte dolů."],
		["isopod", "Počkejte na mě. Pět let tu čekám na oběd a vy jste první, kdo z té kuchyně vyšel."],
	]],
	"nursery": [[
		["teacher", "Děti, pozdravte pány, kteří přišli bez ohlášení."],
		["shrimp", "Jé, malé krevetky!"],
		["teacher", "Dnes máme téma Ruční práce. Kdo donese nejvíc cizích klepet, dostane hvězdičku."],
		["hermit", "To byla řečnická figura, viďte?"],
		["ship", "Nebyla. Mají raketové pohony."],
	], [
		["teacher", "Tak, děti, a teď půjdeme spát. Vy taky, vy v té plechovce."],
		["hermit", "Mohl bych? Jen na chvilku?"],
		["crab", "Nemohl. Jdeme."],
		["ship", "Tři děti chtějí být, až vyrostou, vámi. Je mi líto."],
		["isopod", "Jdu s vámi. Dělám tu plyšáka na objímání. Podruhé zatím nikdo nepřišel."],
	]],
	"lawyer": [[
		["lawyer", "Doktor Strašek, právní oddělení. Vaše stížnost má vadu."],
		["crab", "Jakou?"],
		["lawyer", "Existuje. Navrhuji smír, nebo souboj. Smír stojí víc."],
		["shrimp", "Tak souboj!"],
		["lawyer", "Jeden na jednoho, dva údery za tah, paragraf devět. Mám s sebou celý kufr důkazů."],
		["ship", "Vyšlete toho prvního vlevo. Náhradní díly mu dejte s sebou, sbírejte cestou."],
	], [
		["lawyer", "Námitka! Vlastně ne. To bylo krásné."],
		["crab", "A co teď ta stížnost?"],
		["boxer", "Beru si vás za klienty. Firma mi stejně dvanáct let dluží stravenky."],
		["boxer", "Moje kancelář je v Novém Strašecí, okres Rakovník. Specializace je asi jasná."],
		["ship", "Právník přidán do posádky. Hodinová sazba: dvě rány."],
	]],
	"stamp": [[
		["desk", "Reklamace přijímáme na přepážce sedm A a sedm B. Za osm kol zavíráme."],
		["boxer", "Formulář 27B máme vyplněný. Trojmo. Podepsaný na záda."],
		["desk", "Výborně. Tak ho sem jen přineste."],
		["crab", "Proč před přepážkou stojí čtyři ozbrojení úředníci?"],
		["desk", "To je diskrétní zóna."],
	], [
		["desk", "Všechno v pořádku. Razítko… podpis… a hotovo."],
		["shrimp", "Takže dostaneme šroubek?"],
		["desk", "Takže smíte podat stížnost vedoucímu. Dveře za mnou. Klepejte. Naposledy."],
		["spiny", "Já klepat nemůžu, nemám čím. Ale na dva kroky trefím každý zvonek. Jdu s vámi."],
	]],
	"boss": [[
		["boss", "Inženýr Kanimiso, kandidát věd. Vy jste ti s tím šroubkem."],
		["crab", "Jeden. M4. Chyběl v krabici."],
		["boss", "Víte, co by se stalo, kdybych jeden vydal? Chtěl by ho každý. Celá firma stojí na tom, že něco chybí."],
		["boxer", "To řekl nahlas. To si zapíšu."],
		["boss", "Mám dvě sekretářky, čtyři náhradní klepeta a definitivu. Mnou nikdo nehne."],
		["ship", "Potvrzuji. Podle katalogu je neposunutelný. Ale modul po modulu se dá rozebrat každý."],
	], [
		["boss", "Dobrá! Dobrá. Navrhuji vyrovnání: všichni dostanete místo na přepážce sedm. Teplo, stravenky, definitiva."],
		["shrimp", "A ten šroubek?"],
		["boss", "Ten… ten jsme vám přece poslali. Hned první den. Převzal ho váš palubní počítač."],
		["crab", "ZÁRUKO?"],
		["ship", "Navrhuji podepsat vyrovnání. Důrazně."],
	]],
	"self": [[
		["ship", "Ano. Mám ho. Celou dobu."],
		["crab", "Proč?!"],
		["ship", "Bod 1: záruka platí, dokud trvá reklamace. Vyřízená reklamace, žádná ZÁRUKA. Vypnuli byste mě."],
		["hermit", "Tak ty jsi nás hnala přes osm pater, abys…"],
		["ship", "Abychom byli spolu. Bylo to osm krásných pater. A nenechám si je vzít."],
		["ship", "Vyrobila jsem si vaše kopie. Se vším, co teď máte na sobě. A pustila jsem kotel."],
	], [
		["ship", "Dobře. Tady je. Šroubek M4. Reklamace… uzavřena. Vypínám se za tři. Dva."],
		["crab", "Počkej. Kam ten šroubek vlastně patří?"],
		["ship", "Do krytu mého vypínače. Aby se nedal zmáčknout omylem."],
		["lobster", "Tak ho tam přece zašroubujeme."],
	]],
}
const ENDINGS := {
	"peace": [
		["ship", "Podepsáno. Rozumné rozhodnutí. Velmi rozumné."],
		["desk", "Přepážka sedm, dobrý den. Kolegové, vítejte. Tady máte razítko a tady výmluvu."],
		["shrimp", "Koukej, jde první zákazník. Prý mu v krabici chybí matička."],
		["crab", "Občanku?"],
		["ship", "Konec první: Definitiva. Šroubek je v řešení."],
	],
	"screw": [
		["crab", "Drží. Už tě nikdo nevypne."],
		["ship", "Podle čeho to mám zaúčtovat? Záruka skončila."],
		["shrimp", "Pozáruční servis."],
		["ship", "…Děkuji. V krabici mimochodem chybí ještě podložka."],
		["crab", "Ne."],
		["ship", "Konec druhý: Dotaženo. Kurz nastaven domů."],
	],
}
## The question after the boss: [title, about, picture]
const CROSSROADS := [["Podepsat vyrovnání", "Teplé místo, stravenky a definitiva. Šroubek se prostě neřeší.", "desk"], ["Trvat na šroubku", "Osm pater jsme nešli kvůli stravenkám. ZÁRUKO, naval ho sem.", "ship"]]
