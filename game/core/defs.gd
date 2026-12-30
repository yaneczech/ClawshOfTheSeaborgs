class_name Defs
## All numbers of the game. Nothing here knows about presentation.
## They match the defaults in sim/sim.cpp, where they were balanced.

const STEPS := 3             # how far everybody walks before they do something
const FIRST_STEPS := 2       # the very first turn is shorter, so that starting is no advantage
const ROUNDS := 12
const RADIUS := 4            # the board is a hexagon this big
const CHARGER_HP := 3
const CRATE_EVERY := 2       # a crate lands at the start of every second round
const TEAM := ["crab", "shrimp", "lobster"]

const BORGS := {
	"crab": {"hp": 5, "attack": "shove", "bang": "plow", "module": "weight"},
	"shrimp": {"hp": 5, "attack": "blast", "bang": "boom", "module": "battery"},
	"lobster": {"hp": 5, "attack": "snip", "bang": "whirl", "module": "saw"},
	"hermit": {"hp": 5, "attack": "roll", "bang": "trade", "module": "armor"},
	"boxer": {"hp": 4, "attack": "punch", "bang": "uppercut", "module": "rocket"},
	"fiddler": {"hp": 5, "attack": "slap", "bang": "clap", "module": "bubble"},
	"crayfish": {"hp": 5, "attack": "kick", "bang": "tow", "module": "hammer"},
	"isopod": {"hp": 7, "attack": "press", "bang": "hug", "module": "weight", "steps": 2},       # a heavy one never walks farther
	"spiny": {"hp": 6, "attack": "lunge", "bang": "skewer", "module": "battery"},
}

## The campaign reward has its own cost and stats, outside the ordinary random pool.
const GIANT := {"hp": 10, "attack": "snip", "bang": "whirl", "module": "saw", "steps": 2, "strikes": 2, "cost": 2}

## The tenth one, for whoever has all ten achievements. An ordinary member of a crew otherwise.
const SCAMPI := {"hp": 5, "attack": "pinch", "bang": "burrow", "module": "propeller"}
const EARNED := {"giant": GIANT, "scampi": SCAMPI}

static func borg(kind: String) -> Dictionary: return EARNED.get(kind, BORGS.get(kind, {}))
static func crew_slots(kind: String) -> int: return int(borg(kind).get("cost", 1))
static func knockout_points(kind: String) -> int: return SCORE_OUT * crew_slots(kind)

static func crew_cost(crew: Array) -> int:
	var total := 0
	for one in crew: total += crew_slots(one.kind)
	return total

## `range` counts cells in a straight line. `friends`: may also be used on your own.
## The magnet reaches in every direction, see Battle.pulls(); the mortar too, but only exactly that far.
const ATTACKS := {
	"shove": {"range": 1, "damage": 1, "push": 1, "friends": true, "chargers": true},
	"blast": {"range": 3, "damage": 0, "push": 2, "friends": true, "chargers": false},
	"snip": {"range": 1, "damage": 2, "push": 0, "friends": false, "chargers": true},
	"saw": {"range": 1, "damage": 3, "push": 0, "friends": false, "chargers": true},
	"harpoon": {"range": 3, "damage": 1, "push": 0, "friends": true, "chargers": true},
	"hammer": {"range": 1, "damage": 1, "push": 2, "friends": true, "chargers": true},
	"catapult": {"range": 1, "damage": 1, "push": 1, "friends": true, "chargers": false},      # over its own back, braced or not; friends are not hurt
	"plunger": {"range": 3, "damage": 1, "push": 0, "friends": true, "chargers": true},      # sticks to anybody or to a rock and pulls its owner there
	"torch": {"range": 2, "damage": 2, "push": 0, "friends": false, "chargers": true},
	"eel": {"range": 2, "damage": 1, "push": 0, "friends": false, "chargers": true},
	"mortar": {"range": 3, "damage": 2, "push": 0, "friends": false, "chargers": true},
	"roll": {"range": 4, "damage": 0, "push": 1, "friends": true, "chargers": false},
	"punch": {"range": 1, "damage": 1, "push": 0, "friends": false, "chargers": true},
	"slap": {"range": 1, "damage": 1, "push": 1, "friends": true, "chargers": true},      # around the one who slaps, not away
	"kick": {"range": 1, "damage": 2, "push": 0, "friends": false, "chargers": true},      # and jumps back; with nowhere to jump it is one less
	"press": {"range": 1, "damage": 1, "push": 0, "friends": false, "chargers": true},      # PRESSED when something hard stands behind
	"lunge": {"range": 2, "damage": 2, "push": 0, "friends": false, "chargers": true},      # exactly that far in a line, over anything but a rock
	"magnet": {"range": 3, "damage": 0, "push": 0, "friends": false, "chargers": false},
	"bubble": {"range": 3, "damage": 0, "push": 0, "friends": false, "chargers": false},
	"pinch": {"range": 1, "damage": 1, "push": 0, "friends": false, "chargers": true},      # and the module from the claw is hers, when hers is free
	# The bangs, one for each animal. Nobody braces against them; see Battle.fury.
	"plow": {"range": 1, "damage": 2, "push": 4, "friends": false, "chargers": false},
	"boom": {"range": 2, "damage": 1, "push": 2, "friends": false, "chargers": false},
	"whirl": {"range": 1, "damage": 3, "push": 1, "friends": false, "chargers": true},
	"trade": {"range": 99, "damage": 0, "push": 0, "friends": true, "chargers": false},
	"uppercut": {"range": 1, "damage": 4, "push": 3, "friends": false, "chargers": true},
	"clap": {"range": 1, "damage": 2, "push": 2, "friends": true, "chargers": true},
	"tow": {"range": 1, "damage": 3, "push": 3, "friends": false, "chargers": true},      # over its own back
	"hug": {"range": 2, "damage": 2, "push": 0, "friends": false, "chargers": true},      # pulls the first one in every direction closer, then hits all around
	"skewer": {"range": 2, "damage": 3, "push": 0, "friends": false, "chargers": true},      # every rival in one line
	"burrow": {"range": 4, "damage": 3, "push": 2, "friends": false, "chargers": false},      # under anything, and up right below somebody
}
const PRESSED := 3           # what the press does against a rock or somebody else
const ROUND := ["boom", "whirl", "clap", "hug"]     # these hit everybody within reach at once
const AROUND := ["slap", "clap"]     # these send people around the attacker, to the side that was chosen
const FURY := 7              # what a crew has to lose before it may bang: lives and torn modules
const FURY_LOST := 2         # for somebody who fell into the abyss
const WEAPONS := ["base", "claw", "bang"]

## A claw module is a second attack, a back module works all the time.
const MODULES := {
	"saw": {"slot": "claw"},
	"harpoon": {"slot": "claw"},
	"magnet": {"slot": "claw"},
	"bubble": {"slot": "claw"},
	"hammer": {"slot": "claw"},
	"torch": {"slot": "claw"},
	"eel": {"slot": "claw"},
	"mortar": {"slot": "claw"},
	"catapult": {"slot": "claw"},
	"plunger": {"slot": "claw"},
	"battery": {"slot": "back"},
	"weight": {"slot": "back"},
	"rocket": {"slot": "back"},
	"armor": {"slot": "back"},
	"propeller": {"slot": "back"},
	"speaker": {"slot": "back"},
}

## Lies about like a module, but is used up by whoever steps on it and can use it. Nothing to carry, nothing to tear off.
const SUPPLIES := ["kit", "brew", "glue", "espresso"]
const KIT_HEAL := 2
const ESPRESSO := 2         # of FURY, for the whole team
const BREW_STEPS := 2
const SUPPLY_SHARE := 0.45   # how many crates bring one of them
const CLUTTER := 5           # with this many modules on the floor no crate brings another

## The first game teaches walking, hitting, tearing off and snapping on; the second adds the rest.
const GAMES := [
	{"crates": false, "brace": false, "all": false, "bang": false},
	{"crates": true, "brace": true, "all": false, "bang": false},
	{"crates": true, "brace": true, "all": true, "bang": true},
]
const BASS := 1              # how much harder friends beside a bass box hit
const BASIC := ["saw", "harpoon", "hammer", "torch", "battery", "weight"]     # what falls from above until "all" is allowed, and the kit

## Ways to play. "crew": how many everybody brings, "strikes": attacks per turn, "spares": modules in the pocket.
## "goal": crew (the last one with a crew wins), score (torn modules and knock-outs count), hill (hold the middle).
const MODES := {
	"match": {"seats": 2, "most": 2, "crew": 3, "goal": "crew", "chargers": true},
	"duel": {"seats": 2, "most": 2, "crew": 1, "goal": "crew", "strikes": 2, "spares": 3, "hp": 4, "fury": 4, "crates": 1, "loot": 1},
	"last": {"seats": 3, "most": 4, "crew": 1, "goal": "crew", "strikes": 2, "spares": 2, "hp": 2, "fury": 4, "crates": 1, "boil": 3, "rounds": 14},
	"score": {"seats": 2, "most": 2, "crew": 3, "goal": "score", "target": 7, "crates": 1, "loot": 1},
	"hill": {"seats": 2, "most": 2, "crew": 3, "goal": "hill", "target": 4},
}
## The cards on the screen with games: the first three are GAMES, then come the other modes.
const CARDS := ["match", "match", "match", "duel", "last", "score", "hill"]
const SCORE_TEAR := 1
const SCORE_OUT := 2
const HILL := 1              # the hill reaches this far from the middle
const BOIL_DAMAGE := 2       # for whoever is still in the boiling water when the round ends
const BOIL_EVERY := 2        # rounds between two steps of the boiling edge
const TAPE_ROUNDS := [3, 6, 9]      # when the sticky tape mends everybody by one
const PERKS := ["tank", "coffee", "grip", "crowbar", "spring", "tape", "pocket"]

const MAGNET_LOOSE := 4      # a loose module comes from farther away than one that is worn
const ARMOR_DAMAGE := 2      # for whoever crashes into it
const ARMOR_RETURN := 1      # for whoever hits it from beside
const VENT_PUSH := 2
const VENT_EVERY := 2        # erupts at the end of every second round and bubbles during that round
## How many symmetric pairs of everything a board gets. "loot": extra pairs of modules on the floor.
const BIOMES := {
	"reef": {"rock": 3, "abyss": 2, "stream": 2, "vent": 0, "anemone": 0, "loot": 0},
	"vents": {"rock": 2, "abyss": 1, "stream": 0, "vent": 2, "anemone": 0, "loot": 0},
	"garden": {"rock": 2, "abyss": 2, "stream": 2, "vent": 0, "anemone": 4, "loot": 0},
	"wreck": {"rock": 5, "abyss": 1, "stream": 2, "vent": 0, "anemone": 0, "loot": 1},
	"mud": {"rock": 3, "abyss": 2, "stream": 2, "vent": 0, "anemone": 0, "loot": 0, "hole": true},      # one hole for everybody, all of them connected
}

static func slot(kind: String) -> String: return MODULES[kind].slot if MODULES.has(kind) else "use"
