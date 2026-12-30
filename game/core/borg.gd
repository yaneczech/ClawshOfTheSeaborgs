class_name Borg
extends RefCounted
## One crustacean or one charger. Modules are numbers, see Battle.modules.

var id := 0
var kind := ""               # key of Defs.BORGS, or "charger"
var team := 0
var pos := Vector2i.ZERO
var hp := 1
var max_hp := 1
var dir := 0
var alive := true
var claw := 0
var back := 0
var steps := 0
var acted := false
var braced := false
var stuck := false           # shoved into an anemone: no steps this turn
var bubbled := false         # flies until it hits something and cannot brace
var used: Array[String] = []  # weapons already used this turn
var strikes := 1             # how many it may use
var belt: Array[int] = []    # spare modules; they fill an empty slot at the start of the turn
var boss := false            # nobody moves it, and the match is about it
var bounty_claimed := false  # first module torn from the recruited giant in score mode
var skin := ""               # only how it looks, see Skins
var guard := false           # the hermit already used up its tin for this round

func clone() -> Borg:
	var b := Borg.new()
	b.id = id; b.kind = kind; b.team = team; b.pos = pos; b.hp = hp; b.max_hp = max_hp; b.dir = dir
	b.alive = alive; b.claw = claw; b.back = back; b.steps = steps; b.acted = acted; b.braced = braced
	b.stuck = stuck; b.bubbled = bubbled; b.guard = guard; b.skin = skin
	b.used = used.duplicate(); b.strikes = strikes; b.belt = belt.duplicate(); b.boss = boss; b.bounty_claimed = bounty_claimed
	return b

## Everything about it as plain data, and back. Whatever is added above goes along by itself.
func pack() -> Dictionary: return Battle.fields(self)

static func unpack(data: Dictionary) -> Borg:
	var b := Borg.new()
	return b if Battle.refill(b, data) and (b.is_charger() or not Defs.borg(b.kind).is_empty()) else null

## Action points belong to this one alone: every step is one, every attack is one. The last attack gives up the steps that are left, unless there is a propeller.
func points() -> int: return budget().x + budget().y

## Steps and attacks it still has.
func budget() -> Vector2i: return Vector2i.ZERO if not alive or acted or is_charger() else Vector2i(steps, maxi(0, strikes - used.size()))

## Whose body it has. The boss follows the rules of a lobster, but nobody would say so to his face.
func look() -> String: return "giant" if boss else kind

## The recruited giant has the same massive body, without the campaign defeat condition.
func huge() -> bool: return boss or kind == "giant"

func is_charger() -> bool: return kind == "charger"
