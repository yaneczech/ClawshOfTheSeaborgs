class_name Story
## The campaign in words, in the language that is spoken just now; see Words.

const PERK_ICONS := {"tank": "charger", "coffee": "coffee", "grip": "stuck", "crowbar": "snip", "spring": "shove", "tape": "brace", "pocket": "swap"}

static var PEOPLE: Dictionary = StoryCs.PEOPLE
static var UI: Dictionary = StoryCs.UI
static var PERKS: Dictionary = StoryCs.PERKS
static var RESULT: Dictionary = StoryCs.RESULT
static var GOALS: Dictionary = StoryCs.GOALS
static var MISSIONS: Dictionary = StoryCs.MISSIONS
static var PROLOGUE: Array = StoryCs.PROLOGUE
static var TALES: Dictionary = StoryCs.TALES
static var ENDINGS: Dictionary = StoryCs.ENDINGS
static var CROSSROADS: Array = StoryCs.CROSSROADS

static func speak(tongue: String) -> void:
	var from: Dictionary = (load("res://game/core/story_%s.gd" % tongue) as Script).get_script_constant_map()
	PEOPLE = from.PEOPLE
	UI = from.UI
	PERKS = from.PERKS
	RESULT = from.RESULT
	GOALS = from.GOALS
	MISSIONS = from.MISSIONS
	PROLOGUE = from.PROLOGUE
	TALES = from.TALES
	ENDINGS = from.ENDINGS
	CROSSROADS = from.CROSSROADS

static func goal(id: String) -> String:
	var plan: Dictionary = Campaign.MISSIONS[id]
	match plan.goal:
		"score", "hill": return Words.GOALS[plan.goal] % plan.target
		"survive", "reach", "boss": return Words.GOALS[plan.goal] % plan.rounds
	if plan.has("chargers"): return GOALS.chargers
	if plan.has("strikes"): return GOALS.strikes
	return GOALS.all + (GOALS.boil % plan.boil if plan.has("boil") else "")
