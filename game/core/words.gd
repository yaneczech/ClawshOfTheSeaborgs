class_name Words
## Every sentence of the game, in the language that is spoken just now. The words themselves are in WordsCs and WordsEn.
## A caption is read when a screen is made, so a change of language makes the screen anew.

const LANGUAGES := {"cs": "Česky", "en": "English"}
static var language := "cs"

## What the computer speaks: Czech for Czechs and Slovaks, English for the rest of the sea.
static func native() -> String: return "cs" if OS.get_locale_language() in ["cs", "sk"] else "en"

static func talk(wish: String) -> void:
	language = wish if LANGUAGES.has(wish) else native()
	speak(language)
	Story.speak(language)

const CHATTY := [["out", 0.85], ["exit", 1.0], ["fall", 0.6], ["refit", 0.5], ["bubble", 0.6], ["stuck", 0.6], ["tear", 0.5], ["burst", 0.6], ["use", 0.45], ["snap", 0.35], ["bump", 0.35], ["scald", 0.8], ["held", 0.35], ["turn", 0.16]]

static var SIDES: Array = WordsCs.SIDES
static var NAMES: Dictionary = WordsCs.NAMES
static var SHORT: Dictionary = WordsCs.SHORT
static var NICKS: Dictionary = WordsCs.NICKS
static var TRAITS: Dictionary = WordsCs.TRAITS
static var STATES: Dictionary = WordsCs.STATES
static var BIOMES: Dictionary = WordsCs.BIOMES
static var CREW: Dictionary = WordsCs.CREW
static var ATTACKS: Dictionary = WordsCs.ATTACKS
static var TIPS: Dictionary = WordsCs.TIPS
static var TIP: String = WordsCs.TIP
static var DRILLS: Dictionary = WordsCs.DRILLS
static var DRILL: Dictionary = WordsCs.DRILL
static var BANG: Dictionary = WordsCs.BANG
static var MODULES: Dictionary = WordsCs.MODULES
static var NO_CLAW: Array = WordsCs.NO_CLAW
static var CHARGER: String = WordsCs.CHARGER
static var GROUND: Dictionary = WordsCs.GROUND
static var MOTTO: String = WordsCs.MOTTO
static var MENU: Dictionary = WordsCs.MENU
static var PICK: Dictionary = WordsCs.PICK
static var DRIVERS: Array = WordsCs.DRIVERS
static var NET: Dictionary = WordsCs.NET
static var CHAT: Dictionary = WordsCs.CHAT
static var NETS: Dictionary = WordsCs.NETS
static var GAMES: Array = WordsCs.GAMES
static var BATTLE: Dictionary = WordsCs.BATTLE
static var GOALS: Dictionary = WordsCs.GOALS
static var LEGEND: Dictionary = WordsCs.LEGEND
static var RESULT: Dictionary = WordsCs.RESULT
static var CROWD: Dictionary = WordsCs.CROWD
static var TOYS: Dictionary = WordsCs.TOYS
static var FINDS: Dictionary = WordsCs.FINDS
static var FEATS: Dictionary = WordsCs.FEATS
static var PAUSE: Dictionary = WordsCs.PAUSE
static var PICTURE: Dictionary = WordsCs.PICTURE
static var HELP: Array = WordsCs.HELP
static var KEYS: Array = WordsCs.KEYS
static var KEYS_PAD: Array = WordsCs.KEYS_PAD
static var PAD_MAP: Dictionary = WordsCs.PAD_MAP
static var LESSONS: Array = WordsCs.LESSONS
static var NEXT: String = WordsCs.NEXT
static var SKIP: String = WordsCs.SKIP
static var GOT_IT: String = WordsCs.GOT_IT
static var SHOUTS: Dictionary = WordsCs.SHOUTS
static var QUIPS: Dictionary = WordsCs.QUIPS
static var COMPUTER: Dictionary = WordsCs.COMPUTER
static var CHAINS: Dictionary = WordsCs.CHAINS
static var LOADING: Dictionary = WordsCs.LOADING

static func speak(tongue: String) -> void:
	var from: Dictionary = (load("res://game/core/words_%s.gd" % tongue) as Script).get_script_constant_map()
	SIDES = from.SIDES
	NAMES = from.NAMES
	SHORT = from.SHORT
	NICKS = from.NICKS
	TRAITS = from.TRAITS
	STATES = from.STATES
	BIOMES = from.BIOMES
	CREW = from.CREW
	ATTACKS = from.ATTACKS
	TIPS = from.TIPS
	TIP = from.TIP
	DRILLS = from.DRILLS
	DRILL = from.DRILL
	BANG = from.BANG
	MODULES = from.MODULES
	NO_CLAW = from.NO_CLAW
	CHARGER = from.CHARGER
	GROUND = from.GROUND
	MOTTO = from.MOTTO
	MENU = from.MENU
	PICK = from.PICK
	DRIVERS = from.DRIVERS
	NET = from.NET
	CHAT = from.CHAT
	NETS = from.NETS
	GAMES = from.GAMES
	BATTLE = from.BATTLE
	GOALS = from.GOALS
	LEGEND = from.LEGEND
	RESULT = from.RESULT
	CROWD = from.CROWD
	TOYS = from.TOYS
	FINDS = from.FINDS
	FEATS = from.FEATS
	PAUSE = from.PAUSE
	PICTURE = from.PICTURE
	HELP = from.HELP
	KEYS = from.KEYS
	KEYS_PAD = from.KEYS_PAD
	PAD_MAP = from.PAD_MAP
	LESSONS = from.LESSONS
	NEXT = from.NEXT
	SKIP = from.SKIP
	GOT_IT = from.GOT_IT
	SHOUTS = from.SHOUTS
	QUIPS = from.QUIPS
	COMPUTER = from.COMPUTER
	CHAINS = from.CHAINS
	LOADING = from.LOADING

static var fork: RegEx
## "{Click|Go to} a cell": the first for the mouse, the second for a gamepad.
static func by(line: String) -> String:
	if fork == null: fork = RegEx.create_from_string("\\{([^|}]*)\\|([^}]*)\\}")
	var result := fork.sub(line, "$2" if Pad.on else "$1", true)
	if "[pad:move]" in result:
		var movement := ("levé páčky" if language == "cs" else "left stick")
		if Pad.steam.native():
			var key := "ls" if not Pad.steam.button_origins("ls").is_empty() else "dpad"
			movement = Glyph.label(key)
		result = result.replace("[pad:move]", movement)
	if "[pad:end]" in result:
		result = result.replace("[pad:end]", Glyph.label("view") + " (" + PAUSE.ends[1 if Pad.twice else 0] + ")")
	for key: String in ["a", "b", "x", "y", "lt", "rt", "lb", "rb", "view", "menu"]:
		var token := "[pad:" + key + "]"
		if token in result: result = result.replace(token, Glyph.label(key))
	return result

static func count(number: int, forms: Array) -> String:
	return forms[1] if number == 1 else (forms[2] if number in [2, 3, 4] else forms[0])

## The line under the round: what this match is about. The usual goal is said in the first round only, then ""; `always` for a page that has room.
static func goal(b: Battle, always := false) -> String:
	if GOALS.has(b.mode) and b.goal == "crew": return GOALS[b.mode] % b.boil_from if b.mode == "last" else GOALS[b.mode]
	match b.goal:
		"score", "hill":
			var key := "giant_" + b.goal if b.units.any(func(u): return u.kind == "giant") else b.goal
			return GOALS[key] % b.target
		"survive", "reach", "boss": return GOALS[b.goal] % b.rounds
	if b.boil_from > 0: return GOALS.boil % b.boil_from
	if not always and b.round_no > 1: return ""
	return GOALS.chargers if b.units.any(func(u): return u.is_charger()) else GOALS.crew
