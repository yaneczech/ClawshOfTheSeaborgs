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
	"crab": {"hp": 5, "attack": "shove", "module": "weight"},
	"shrimp": {"hp": 5, "attack": "blast", "module": "battery"},
	"lobster": {"hp": 5, "attack": "snip", "module": "saw"},
	"hermit": {"hp": 5, "attack": "roll", "module": "armor"},
	"boxer": {"hp": 4, "attack": "punch", "module": "rocket"},
}

## `range` counts cells in a straight line. `friends`: may also be used on your own.
## The magnet is the exception: it reaches in every direction, see Battle.pulls().
const ATTACKS := {
	"shove": {"range": 1, "damage": 1, "push": 1, "friends": true, "chargers": true},
	"blast": {"range": 3, "damage": 0, "push": 2, "friends": true, "chargers": false},
	"snip": {"range": 1, "damage": 2, "push": 0, "friends": false, "chargers": true},
	"saw": {"range": 1, "damage": 3, "push": 0, "friends": false, "chargers": true},
	"harpoon": {"range": 3, "damage": 1, "push": 0, "friends": true, "chargers": true},
	"roll": {"range": 4, "damage": 0, "push": 1, "friends": true, "chargers": false},
	"punch": {"range": 1, "damage": 1, "push": 0, "friends": false, "chargers": true},
	"magnet": {"range": 3, "damage": 0, "push": 0, "friends": false, "chargers": false},
	"bubble": {"range": 3, "damage": 0, "push": 0, "friends": false, "chargers": false},
}

## A claw module is a second attack, a back module works all the time.
const MODULES := {
	"saw": {"slot": "claw"},
	"harpoon": {"slot": "claw"},
	"magnet": {"slot": "claw"},
	"bubble": {"slot": "claw"},
	"battery": {"slot": "back"},
	"weight": {"slot": "back"},
	"rocket": {"slot": "back"},
	"armor": {"slot": "back"},
}

## The first game teaches walking, hitting, tearing off and snapping on; the second adds the rest.
const GAMES := [
	{"crates": false, "brace": false, "all": false},
	{"crates": true, "brace": true, "all": false},
	{"crates": true, "brace": true, "all": true},
]
const BASIC := ["saw", "harpoon", "battery", "weight"]     # what falls from above until "all" is allowed

const MAGNET_LOOSE := 4      # a loose module comes from farther away than one that is worn
const ARMOR_DAMAGE := 2      # for whoever crashes into it
const VENT_PUSH := 2
const VENT_EVERY := 2        # erupts at the end of every second round and bubbles during that round
## How many symmetric pairs of everything a board gets. "loot": extra pairs of modules on the floor.
const BIOMES := {
	"reef": {"rock": 3, "abyss": 2, "stream": 2, "vent": 0, "anemone": 0, "loot": 0},
	"vents": {"rock": 2, "abyss": 1, "stream": 0, "vent": 2, "anemone": 0, "loot": 0},
	"garden": {"rock": 2, "abyss": 2, "stream": 2, "vent": 0, "anemone": 4, "loot": 0},
	"wreck": {"rock": 5, "abyss": 1, "stream": 2, "vent": 0, "anemone": 0, "loot": 1},
}
