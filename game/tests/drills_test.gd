extends SceneTree
## The training ground: the shown way works, and how many of all first moves lead to the goal (more than a few would teach nothing).
var bad := 0
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1

## Everything one turn may hold, by brute force. Counts ends of the turn: [good, all].
func explore(index: int, b: Battle, seen: Array, tally: Array, known: Dictionary) -> void:
	if Drills.met(index, b, seen):
		tally[0] += 1
		return
	var mark := b.checksum()
	if known.has(mark): return
	known[mark] = true
	var last := true
	for unit in b.team(0):
		for weapon in Defs.WEAPONS:
			for cell in b.targets(unit, weapon):
				for turn in b.sides(unit, weapon, cell):
					var next := b.clone()
					next.do_attack(next.by_id(unit.id), weapon, cell, turn)
					last = false
					explore(index, next, seen + next.take_log(), tally, known)
		# From one place to another only once, or there is no end to it.
		if not seen.is_empty() and seen[-1].type in ["walk", "snap"] and Drills.LIST[index].key != "brew": continue
		for to in b.reachable(unit):
			var next := b.clone()
			next.do_move(next.by_id(unit.id), to)
			explore(index, next, seen + next.take_log(), tally, known)
	if last: tally[1] += 1

func _initialize() -> void:
	Drills.whole = false
	expect(Drills.LIST.slice(Drills.many()).all(func(d): return d.ours[0][0] == "scampi") and Drills.LIST.slice(0, Drills.many()).all(func(d): return d.ours[0][0] != "scampi"), "nobody hears of the langoustine before she is earned")
	Drills.whole = true
	expect(Drills.ROWS.reduce(func(a, b): return a + b) == Drills.LIST.size() and Words.DRILL.rows.size() == Drills.ROWS.size(), "the rows are full")
	var attacks := {}
	var modules := {}
	var supplies := {}
	for index in Drills.LIST.size():
		var key: String = Drills.LIST[index].key
		var b := Drills.make(index)
		var seen := []
		for unit in b.units:
			for number in [unit.claw, unit.back] + Array(unit.belt):
				if number != 0: modules[b.kind_of(number)] = true
		for number in b.loose.values():
			if b.is_supply(number): supplies[b.kind_of(number)] = true
		expect(Words.DRILLS.has(key) and Words.DRILLS[key].size() == 3, key + " has its words")
		expect(b.team(0).all(func(u): return u.steps == Defs.borg(u.kind).get("steps", Defs.STEPS) + b.team(0).filter(func(v): return b.wears(v,"battery")).size()), key + " starts with all its steps")
		expect(not Drills.met(index, b, seen), key + " is not done yet")
		var done := true
		for command in Drills.commands(index):
			if Drills.met(index, b, seen): done = false      # the last step must be needed
			if command.t == "attack": attacks[b.attack_of(b.by_id(command.id), command.weapon)] = true
			done = BattleView.carry_out(b, command) and done
			seen.append_array(b.take_log())
		expect(done and Drills.met(index, b, seen) and b.winner < 0, key + " can be done as shown")
		var tally := [0, 0]
		explore(index, Drills.make(index), [], tally, {})
		print("      ", key, ": good ends ", tally[0], ", bad ends ", tally[1])
		expect(tally[0] > 0 and tally[1] > 0, key + " can go wrong too")
	for how in Defs.ATTACKS:
		expect(Words.TIPS.has(how), how + " has a tip")
		expect(attacks.has(how), how + " is used in a demonstration")
	for kind in Defs.MODULES: expect(modules.has(kind), kind + " appears equipped in a drill")
	for kind in Defs.SUPPLIES: expect(supplies.has(kind), kind + " appears in a drill")
	print("DRILLS ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
