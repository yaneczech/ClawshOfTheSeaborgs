class_name Drills
## The training ground: one situation, one turn, one trick. What they say is in Words.DRILLS under the same key.

## cells: what is not sand. ours, theirs: [kind, cell, module, more], where more may hold hp and braced.
## want: how many of these events have to happen during the turn (see count), and wear: which module we must wear in the end.
## way: how it can be done; the first number says who of ours does it. It is played when somebody asks to be shown.
const LIST := [
	{"key": "snip", "icon": "snip", "ours": [["lobster", Vector2i(-2, 0)], ["crab", Vector2i(2, -2)]], "theirs": [["crab", Vector2i(1, 0), "hammer"]],
		"want": {"claw": 1, "wear": "hammer"}, "way": [[0, "move", Vector2i(0, 0)], [0, "base", Vector2i(1, 0)], [1, "move", Vector2i(2, 0)]]},
	{"key": "shove", "icon": "shove", "cells": {Vector2i(2, 0): "rock", Vector2i(3, -1): "rock"}, "ours": [["crab", Vector2i(-2, 1)]], "theirs": [["lobster", Vector2i(1, 0), "battery"]],
		"want": {"back": 1}, "way": [[0, "move", Vector2i(0, 1)], [0, "base", Vector2i(1, 0), 1]]},
	{"key": "blast", "icon": "blast", "cells": {Vector2i(2, -2): "abyss", Vector2i(3, -2): "abyss"}, "ours": [["shrimp", Vector2i(-4, 1)]], "theirs": [["crab", Vector2i(0, 0)]],
		"want": {"fall": 1}, "way": [[0, "move", Vector2i(-2, 2)], [0, "base", Vector2i(0, 0)]]},
	{"key": "roll", "icon": "roll", "cells": {Vector2i(2, 0): "abyss", Vector2i(2, 1): "abyss"}, "ours": [["hermit", Vector2i(-4, 1)]], "theirs": [["shrimp", Vector2i(1, 0)]],
		"want": {"fall": 1}, "way": [[0, "move", Vector2i(-3, 0)], [0, "base", Vector2i(1, 0)]]},
	{"key": "punch", "icon": "punch", "ours": [["boxer", Vector2i(-3, 0)]], "theirs": [["shrimp", Vector2i(0, 0), "", {"hp": 2}], ["lobster", Vector2i(1, 0), "", {"hp": 2}]],
		"want": {"out": 2}, "way": [[0, "move", Vector2i(-1, 0)], [0, "base", Vector2i(0, 0)], [0, "move", Vector2i(0, 0)], [0, "base", Vector2i(1, 0)]]},
	{"key": "slap", "icon": "slap", "cells": {Vector2i(1, 0): "abyss", Vector2i(2, 0): "abyss"}, "ours": [["fiddler", Vector2i(-3, 1)]], "theirs": [["crab", Vector2i(0, 0)]],
		"want": {"fall": 1}, "way": [[0, "move", Vector2i(0, 1)], [0, "base", Vector2i(0, 0), 1]]},
	{"key": "kick", "icon": "kick", "cells": {Vector2i(-1, 0): "rock", Vector2i(-1, 1): "rock"}, "ours": [["crayfish", Vector2i(-3, 2)]], "theirs": [["crab", Vector2i(1, 0), "", {"hp": 2}]],
		"want": {"out": 1}, "way": [[0, "move", Vector2i(0, 1)], [0, "base", Vector2i(1, 0)]]},
	{"key": "press", "icon": "press", "cells": {Vector2i(2, -1): "rock", Vector2i(3, -1): "rock"}, "ours": [["isopod", Vector2i(-2, 2)]], "theirs": [["lobster", Vector2i(1, 0), "", {"hp": 3}]],
		"want": {"out": 1}, "way": [[0, "move", Vector2i(0, 1)], [0, "base", Vector2i(1, 0)]]},
	{"key": "lunge", "icon": "lunge", "cells": {Vector2i(0, 0): "abyss", Vector2i(0, 1): "abyss", Vector2i(1, -1): "abyss"}, "ours": [["spiny", Vector2i(-3, 1)]], "theirs": [["boxer", Vector2i(1, 0), "", {"hp": 2}]],
		"want": {"out": 1}, "way": [[0, "move", Vector2i(-1, 0)], [0, "base", Vector2i(1, 0)]]},

	{"key": "harpoon", "icon": "harpoon", "cells": {Vector2i(0, 0): "abyss", Vector2i(0, 1): "abyss", Vector2i(1, -1): "abyss"}, "ours": [["lobster", Vector2i(-3, 1), "harpoon"]], "theirs": [["boxer", Vector2i(1, 0)]],
		"want": {"fall": 1}, "way": [[0, "move", Vector2i(-2, 0)], [0, "claw", Vector2i(1, 0)]]},
	{"key": "hammer", "icon": "hammer", "cells": {Vector2i(0, -2): "abyss", Vector2i(1, -3): "abyss"}, "ours": [["crab", Vector2i(-3, 2), "hammer"]], "theirs": [["hermit", Vector2i(0, 0)]],
		"want": {"fall": 1}, "way": [[0, "move", Vector2i(0, 1)], [0, "claw", Vector2i(0, 0)]]},
	{"key": "torch", "icon": "torch", "ours": [["lobster", Vector2i(-3, 1), "torch"]], "theirs": [["crab", Vector2i(0, 0), "", {"hp": 2}], ["shrimp", Vector2i(1, 0), "", {"hp": 1}]],
		"want": {"out": 2}, "way": [[0, "move", Vector2i(-1, 0)], [0, "claw", Vector2i(0, 0)]]},
	{"key": "eel", "icon": "eel", "ours": [["shrimp", Vector2i(-3, 0), "eel"]], "theirs": [["lobster", Vector2i(0, 0), "", {"hp": 1}], ["boxer", Vector2i(1, -1), "", {"hp": 1}], ["crab", Vector2i(0, 1), "", {"hp": 1}]],
		"want": {"out": 3}, "way": [[0, "move", Vector2i(-2, 0)], [0, "claw", Vector2i(0, 0)]]},
	{"key": "mortar", "icon": "mortar", "cells": {Vector2i(0, 0): "rock", Vector2i(0, 1): "rock", Vector2i(1, -1): "rock"}, "ours": [["hermit", Vector2i(-1, 0), "mortar"]], "theirs": [["shrimp", Vector2i(1, 0), "", {"hp": 2}]],
		"want": {"out": 1}, "way": [[0, "move", Vector2i(-2, 0)], [0, "claw", Vector2i(1, 0)]]},
	{"key": "catapult", "icon": "catapult", "cells": {Vector2i(-1, 0): "abyss", Vector2i(-1, 1): "abyss", Vector2i(-2, 1): "abyss"}, "ours": [["lobster", Vector2i(-1, 3), "catapult"]], "theirs": [["crab", Vector2i(1, 0), "", {"braced": true}]],
		"want": {"fall": 1}, "way": [[0, "move", Vector2i(0, 0)], [0, "claw", Vector2i(1, 0)]]},
	{"key": "plunger", "icon": "plunger", "cells": {Vector2i(-1, -1): "abyss", Vector2i(-1, 0): "abyss", Vector2i(-1, 1): "abyss"}, "ours": [["lobster", Vector2i(-3, 1), "plunger"]], "theirs": [["boxer", Vector2i(1, 0), "", {"hp": 1}]],
		"want": {"out": 1}, "way": [[0, "move", Vector2i(-2, 0)], [0, "claw", Vector2i(1, 0)]]},
	{"key": "propeller", "icon": "snip", "ours": [["lobster", Vector2i(0, 0), "propeller"]], "theirs": [["crab", Vector2i(1, 0), "saw"]],
		"want": {"claw": 1, "wear": "saw"}, "way": [[0, "base", Vector2i(1, 0)], [0, "move", Vector2i(2, 0)]]},

	{"key": "crash", "icon": "blast", "ours": [["shrimp", Vector2i(-4, 1)]], "theirs": [["boxer", Vector2i(0, 0), "rocket"], ["crab", Vector2i(1, 0), "battery"]],
		"want": {"back": 2}, "way": [[0, "move", Vector2i(-2, 0)], [0, "base", Vector2i(0, 0)]]},
	{"key": "speaker", "icon": "snip", "ours": [["shrimp", Vector2i(-3, 1), "speaker"], ["lobster", Vector2i(-2, 3)]], "theirs": [["crab", Vector2i(1, 0), "", {"hp": 3}]],
		"want": {"out": 1}, "way": [[0, "move", Vector2i(0, 0)], [1, "move", Vector2i(0, 1)], [1, "base", Vector2i(1, 0)]]},
	{"key": "magnet", "icon": "magnet", "ours": [["shrimp", Vector2i(-3, 1), "magnet"], ["lobster", Vector2i(-2, -1), "saw"]], "theirs": [["boxer", Vector2i(0, 0), "armor", {"hp": 3}]],
		"want": {"out": 1}, "way": [[0, "claw", Vector2i(0, 0)], [1, "move", Vector2i(-1, 0)], [1, "claw", Vector2i(0, 0)]]},
	{"key": "bubble", "icon": "bubble", "cells": {Vector2i(4, 0): "abyss", Vector2i(4, -1): "abyss", Vector2i(3, 1): "abyss"}, "ours": [["lobster", Vector2i(-2, 0), "bubble"], ["shrimp", Vector2i(-2, 2)]], "theirs": [["crab", Vector2i(1, 0), "", {"braced": true}]],
		"want": {"fall": 1}, "way": [[0, "claw", Vector2i(1, 0)], [1, "move", Vector2i(0, 0)], [1, "base", Vector2i(1, 0)]]},
	{"key": "friend", "icon": "blast", "ours": [["shrimp", Vector2i(-4, 1)], ["lobster", Vector2i(-3, 1)]], "theirs": [["boxer", Vector2i(3, 1), "", {"hp": 2}]],
		"want": {"out": 1}, "way": [[0, "base", Vector2i(-3, 1)], [1, "move", Vector2i(2, 1)], [1, "base", Vector2i(3, 1)]]},
	{"key": "bang", "icon": "boom", "cells": {Vector2i(3, 0): "abyss", Vector2i(0, 3): "abyss", Vector2i(0, -3): "abyss"}, "ours": [["shrimp", Vector2i(-2, 1)]],
		"theirs": [["crab", Vector2i(1, 0), "", {"braced": true}], ["lobster", Vector2i(0, 1), "", {"braced": true}], ["boxer", Vector2i(0, -1), "", {"braced": true}]], "fury": true,
		"want": {"fall": 3}, "way": [[0, "move", Vector2i(0, 0)], [0, "bang", Vector2i(1, 0)]]},
]
const ROWS := [9, 8, 6]      # own attacks, modules, all together
const PLAYER := 0

## Which row an exercise is in, and which one of it.
static func place(index: int) -> Vector2i:
	var row := 0
	while index >= ROWS[row]:
		index -= ROWS[row]
		row += 1
	return Vector2i(index, row)

static func find(key: String) -> int:
	for index in LIST.size(): if LIST[index].key == key: return index
	return -1

static func make(index: int) -> Battle:
	var drill: Dictionary = LIST[index]
	var b := Battle.new()
	b.cells = LevelGen.plain()
	for cell in drill.get("cells", {}): b.cells[cell].t = drill.cells[cell]
	b.game = 2
	b.fury_full = Defs.FURY if drill.get("fury", false) else 0
	b.crate_every = 99
	b.rounds = 99
	b.round_no = 3                    # the first turn would be shorter
	# Somebody is always still on the way, so knocking everybody out ends the exercise and not a match.
	b.waves = [{"round": 99, "team": 1}]
	for who in 2:
		for one in drill[["ours", "theirs"][who]]:
			var module: String = one[2] if one.size() > 2 and Defs.MODULES.has(one[2]) else ""
			var unit := b.add_unit(one[0], who, one[1], module)
			var more: Dictionary = one[3] if one.size() > 3 else {}
			b.dress(unit, more)
	b.start()
	if b.fury_full > 0: b.fury[PLAYER] = b.fury_full
	for i in drill.theirs.size():
		if drill.theirs[i].size() > 3: b.units[drill.ours.size() + i].braced = drill.theirs[i][3].get("braced", false)
	b.take_log()
	return b

## Its `way` as commands of BattleView.
static func commands(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for step in LIST[index].way:
		if step[1] == "move": result.append({"t": "move", "id": step[0] + 1, "to": step[2]})
		else: result.append({"t": "attack", "id": step[0] + 1, "weapon": step[1], "at": step[2], "turn": step[3] if step.size() > 3 else 0})
	return result

## Was it done? `events` are all of this turn.
static func met(index: int, battle: Battle, events: Array) -> bool:
	var want: Dictionary = LIST[index].want
	for what in want:
		if what == "wear":
			if not battle.team(PLAYER).any(func(u): return battle.wears(u, want.wear)): return false
		elif count(what, battle, events) < want[what]: return false
	return true

## fall: into the abyss, out: knocked out either way, claw and back: modules they lost.
static func count(what: String, battle: Battle, events: Array) -> int:
	return events.filter(func(e):
		if not e.has("id") or battle.by_id(e.id).team == PLAYER: return false
		match what:
			"fall": return e.type == "fall"
			"out": return e.type in ["fall", "out"]
		return e.type == "tear" and e.slot == what).size()
