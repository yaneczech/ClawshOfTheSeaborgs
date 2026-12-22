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
var guard := false           # the hermit already used up its tin for this round

func clone() -> Borg:
	var b := Borg.new()
	b.id = id; b.kind = kind; b.team = team; b.pos = pos; b.hp = hp; b.max_hp = max_hp; b.dir = dir
	b.alive = alive; b.claw = claw; b.back = back; b.steps = steps; b.acted = acted; b.braced = braced
	b.stuck = stuck; b.bubbled = bubbled; b.guard = guard
	return b

func is_charger() -> bool: return kind == "charger"
