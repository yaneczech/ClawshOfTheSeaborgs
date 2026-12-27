extends SceneTree
## A match that was saved and read again goes on exactly like the one that never stopped; damaged files are ignored.
## Godot --headless --path . -s res://game/tests/saved_test.gd
var bad := 0
var count := 0
func expect(ok: bool, what: String) -> void:
	count += 1
	if ok: return
	bad += 1
	print("FAIL  ", what)
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	for card in Defs.CARDS.size(): for go in 3: play(LevelGen.make(open_match(card, go)), "%s %d" % [Defs.CARDS[card], go], {"card": card, "first": 0, "biome": "reef", "seats": [-1, 1, -2, -2], "crews": [], "worn": [[0, 1, 2, 3], [0, 1, 2, 3]]}, Saved.MATCH)
	for id in Campaign.MISSIONS:
		var c := Campaign.new()
		play(LevelGen.make(c.trial(id, 7)), id, {"mission": id, "fit": c.fit}, Saved.MISSION)
	damage()
	for slot in [Saved.MATCH, Saved.MISSION]: Saved.drop(slot)
	expect(Saved.read(Saved.MATCH).is_empty(), "what was dropped is gone")
	print("%d checks, %d wrong" % [count, bad])
	print("SAVED ", "PASS" if bad == 0 else "FAILED")
	quit(mini(bad, 1))

func open_match(card: int, go: int) -> Dictionary:
	var setup := {"seed": 100 + card * 10 + go, "game": mini(card, 2), "mode": Defs.CARDS[card], "first": go % 2}
	if card < 2: return setup
	var plan: Dictionary = Defs.MODES[setup.mode]
	var rng := RandomNumberGenerator.new()
	rng.seed = setup.seed
	setup.biome = Defs.BIOMES.keys()[(card + go) % Defs.BIOMES.size()]
	setup.crews = []
	for who in plan.seats + (go if plan.most > 2 and go < 2 else 0):
		var crew := []
		for i in plan.crew:
			var one := {"kind": Defs.BORGS.keys()[(i + who + go) % Defs.BORGS.size()], "module": Defs.MODULES.keys()[rng.randi() % Defs.MODULES.size()]}
			if plan.has("spares"): one.spares = range(plan.spares).map(func(_k): return Defs.MODULES.keys()[rng.randi() % Defs.MODULES.size()])
			crew.append(one)
		setup.crews.append(crew)
	return setup

## Two copies: one is played through, the other one goes over the disk before every action.
func play(b: Battle, what: String, more: Dictionary, slot: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	more.merge({"drivers": range(b.teams).map(func(_k): return 1), "scenery": 3})
	b.take_log()
	var acts := 0
	while b.winner < 0 and acts < 400:
		acts += 1
		Saved.write(slot, b, more)
		var kept := Saved.read(slot)
		if kept.is_empty():
			expect(false, "%s can be read again after %d actions" % [what, acts])
			return
		var twin: Battle = kept.battle
		var c: Dictionary = Brain.think(b, rng, 1.0)
		var ok := BattleView.carry_out(b, c)
		if not ok:
			c = {"t": "end"}
			BattleView.carry_out(b, c)
		BattleView.carry_out(twin, c)
		if b.checksum() != twin.checksum() or b.take_log() != twin.take_log() or b.pack() != twin.pack():
			expect(false, "%s differs after %d actions, %s" % [what, acts, c])
			return
	expect(b.winner >= 0, "%s comes to its end" % what)
	# The game may go away while the winner is still cheering.
	Saved.write(slot, b, more)
	expect(Saved.read(slot).battle.winner == b.winner, "%s remembers who won" % what)

func damage() -> void:
	var b := LevelGen.make(open_match(2, 0))
	var more := {"drivers": [-1, 1], "scenery": 3, "card": 2, "first": 0, "biome": "reef", "seats": [-1, 1, -2, -2], "crews": [], "worn": [[0, 1, 2, 3], [0, 1, 2, 3]]}
	var file := Saved.path(Saved.MATCH)
	Saved.write(Saved.MATCH, b, more)
	var whole := FileAccess.get_file_as_bytes(file)
	expect(not Saved.read(Saved.MATCH).is_empty(), "a whole file is read")
	for cut in [0, 3, 4, 9, whole.size() / 2, whole.size() - 1]:
		put(file, whole.slice(0, cut))
		expect(Saved.read(Saved.MATCH).is_empty(), "%d bytes of it are nothing" % cut)
	for at in [0, 5, 60, whole.size() - 2]:
		var bent := whole.duplicate()
		bent[at] = bent[at] ^ 0xff
		put(file, bent)
		expect(Saved.read(Saved.MATCH).is_empty(), "one wrong byte at %d is noticed" % at)
	# The power went out between writing and the change of names.
	DirAccess.remove_absolute(file)
	put(file + Store.ASIDE, whole)
	expect(not Saved.read(Saved.MATCH).is_empty(), "the one aside is good enough")
	# A later version may have thrown something out.
	for change in [func(d): d.battle.units[0].kind = "whale", func(d): d.battle.modules[1] = "laser", func(d): d.battle.biome = "moon", func(d): d.battle.round_no = "three", func(d): d.battle.units = [5], func(d): d.battle.dice = [1], func(d): d.battle.side = 7,
			func(d): d.card = 70, func(d): d.drivers = [1], func(d): d.erase("scenery"), func(d): d.worn = [1, 2], func(d): d.battle.score = []]:
		var data: Dictionary = bytes_to_var(whole.slice(4))
		change.call(data)
		var bytes := var_to_bytes(data)
		var all := PackedByteArray([0, 0, 0, 0])
		all.encode_u32(0, hash(bytes))
		put(file, all + bytes)
		DirAccess.remove_absolute(file + Store.ASIDE)
		expect(Saved.read(Saved.MATCH).is_empty(), "what this version does not know is not opened")

func put(where: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(where, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
