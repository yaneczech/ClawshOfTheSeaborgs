extends SceneTree
## Each achievement on a small board: when it is earned, and when it must not be.
## Godot --headless --path . -s res://game/tests/feats_test.gd
var bad := 0
var b: Battle
var feats: Feats

func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func c(x: int, y: int) -> Vector2i: return Vector2i(x, y)

func board(game := 2) -> void:
	b = Battle.new()
	b.cells = LevelGen.plain()
	b.game = game
	b.rng.seed = 5
	for who in 2:
		b.add_unit("charger", who, LevelGen.mirror(c(-4, 0), who))
		b.add_unit("crab", who, LevelGen.mirror(c(0, 4), who))
	feats = Feats.new()
func go() -> void:
	b.start()
	for unit in b.team(0): unit.steps = 3
	b.fury_full = 4
	b.fury = [4, 4]
	b.take_log()
## One command, as the app sees it.
func hit(unit: Borg, weapon: String, at: Vector2i, way := 0, mine := [0]) -> void:
	b.do_attack(unit, weapon, at, way)
	feats.see(b.take_log(), b, mine)
func end(mine := [0]) -> void:
	b.end_turn()
	feats.see(b.take_log(), b, mine)
func has(key: String) -> bool: return key in feats.got

func _initialize() -> void:
	board(); var a := b.add_unit("lobster", 0, c(0, 0), "hammer"); var foe := b.add_unit("crab", 1, c(1, 0)); b.cells[c(2, 0)].t = "abyss"; go()
	hit(a, "claw", foe.pos)
	expect(has("swim") and not has("pair") and not has("back") and not has("taxi"), "over the edge: %s" % [feats.got])
	board(); a = b.add_unit("lobster", 0, c(0, 0), "hammer"); foe = b.add_unit("crab", 1, c(1, 0)); b.cells[c(2, 0)].t = "abyss"; go()
	hit(a, "claw", foe.pos, 0, [1])
	expect(feats.got.is_empty(), "what the computer does is nobody's")
	board(); a = b.add_unit("lobster", 0, c(0, 0), "hammer"); var pal := b.add_unit("crab", 0, c(1, 0)); b.cells[c(2, 0)].t = "abyss"; go()
	hit(a, "claw", pal.pos)
	expect(not pal.alive and feats.got.is_empty(), "a friend over the edge is no success")

	board(); a = b.add_unit("lobster", 0, c(0, 0)); foe = b.add_unit("crab", 1, c(1, 0), "saw"); go()
	hit(a, "base", foe.pos)
	var module: int = b.loose.values()[0] if not b.loose.is_empty() else 0
	expect(feats.stolen.get(module, []) == [0], "it is known who tore it off")
	b.loose.clear(); a.claw = module; a.acted = false; foe.hp = 1
	b.end_turn(); b.end_turn(); feats.see(b.take_log(), b, [0])
	hit(a, "claw", foe.pos)
	expect(has("back") and not foe.alive, "their own saw: %s" % [feats.got])
	board(); a = b.add_unit("lobster", 0, c(0, 0), "saw"); foe = b.add_unit("crab", 1, c(1, 0)); foe.hp = 1; go()
	hit(a, "claw", foe.pos)
	expect(not foe.alive and not has("back"), "his own saw is nothing special")

	board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); pal = b.add_unit("lobster", 0, c(1, 0)); foe = b.add_unit("crab", 1, c(-2, 0)); foe.hp = 1; go()
	hit(a, "claw", pal.pos)
	expect(pal.pos == c(-1, 0) and feats.thrown.has(pal.id), "somebody has been given a lift")
	hit(pal, "base", foe.pos)
	expect(has("taxi") and not foe.alive, "taxi: %s" % [feats.got])
	board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); pal = b.add_unit("lobster", 0, c(1, 0)); foe = b.add_unit("crab", 1, c(-2, 0)); foe.hp = 1; go()
	hit(a, "claw", pal.pos); end(); end(); hit(pal, "base", foe.pos)
	expect(not foe.alive and not has("taxi"), "the next turn is too late")

	board(); a = b.add_unit("spiny", 0, c(0, 0)); foe = b.add_unit("crab", 1, c(1, 0)); var other := b.add_unit("shrimp", 1, c(2, 0)); foe.hp = 1; other.hp = 1; go()
	hit(a, "bang", foe.pos)
	expect(has("pair") and not foe.alive and not other.alive, "two at once")

	board(); a = b.add_unit("lobster", 0, c(0, 0)); foe = b.add_unit("crab", 1, c(1, 0)); go()
	for cause in ["current", "erupt", "scald"]:
		feats.got.clear()
		feats.see([{"type": cause}, {"type": "fall" if cause == "current" else "out", "id": foe.id, "modules": [], "dropped": []}] as Array[Dictionary], b, [0])
		expect(feats.got == (["soup"] if cause == "scald" else ["alibi"]), "%s: %s" % [cause, feats.got])
	feats.got.clear()
	feats.see([{"type": "current"}, {"type": "fall", "id": a.id, "modules": []}] as Array[Dictionary], b, [0])
	expect(feats.got.is_empty(), "one's own is no alibi")

	for armed in [false, true]:
		board(); a = b.add_unit("lobster", 0, c(0, 0), "saw"); foe = b.add_unit("crab", 1, c(1, 0)); go()
		for unit in b.team(1): if unit != foe: unit.alive = false
		foe.hp = 1
		hit(a, "claw" if armed else "base", foe.pos)
		expect(b.winner == 0 and has("bare") != armed, "won %s the saw: %s" % ["with" if armed else "without", feats.got])
		expect(feats.crews.has("lobster") and feats.crews.has("crab") and not has("nine") and not has("last"), "the crew is on the list: %s" % [feats.crews])
	feats.got.clear(); feats.crews = Defs.BORGS.keys().filter(func(k): return k != "crab"); feats.late = true; feats.armed.clear()
	a.alive = false
	var rest := b.team(0)
	rest[0].hp = 2
	feats.won(b)
	expect(rest.size() == 1 and has("nine") and has("last") and not has("bare"), "the last of nine, on his last leg, seen only from the middle: %s" % [feats.got])
	board(1); a = b.add_unit("lobster", 0, c(0, 0)); go(); b.winner = 0; feats.won(b)
	expect(not has("bare"), "the first games are for learning modules")

	feats.stolen = {4: [0]}; feats.armed = [1]; feats.thrown = {3: true}
	var again := Feats.new()
	again.refill(bytes_to_var(var_to_bytes(feats.pack())))
	expect(again.stolen == {4: [0]} and again.armed == [1] and again.thrown == {3: true} and not again.late, "it survives a break")
	again = Feats.new(); again.refill(null)
	expect(again.late, "a match from before has not been watched")
	for tongue in ["cs", "en"]:
		Words.talk(tongue)
		expect(Words.FEATS.list.keys() == Feats.LIST and FeatsScreen.MARKS.keys() == Feats.LIST, tongue + ": everything has its words and a sign")
	coats()
	print("FEATS ", "PASS" if bad == 0 else "FAILED %d" % bad)
	quit(mini(bad, 1))

## A coat goes along with its owner and changes nothing but the look.
func coats() -> void:
	Skins.list = {"test": {"kind": "crab", "look": {"Bone": {"base": "f0b440"}, "Paint": {"base": "ffffff", "rough": 0.9}}}}
	var crew := [{"kind": "crab", "module": "saw", "skin": "test"}, {"kind": "lobster", "module": "battery"}, {"kind": "shrimp", "module": "hammer"}]
	expect(Link.fair_crew(crew, "match") and not Link.fair_crew([crew[1].merged({"skin": "test"}), crew[0], crew[2]], "match"), "a coat fits only whom it was made for")
	expect(Skins.choice("crab") == [""] and Skins.choice("lobster") == [""], "nobody has what was not given to them")
	Skins.owned = ["test"]
	expect(Skins.choice("crab") == ["", "test"], "whoever has it may wear it")
	var setup := {"seed": 7, "game": 2, "mode": "match", "first": 0, "crews": [crew, LevelGen.usual(Defs.TEAM)], "biome": "reef"}
	var one := LevelGen.make(setup)
	var crab: Borg = one.team(0).filter(func(u): return u.kind == "crab")[0]
	expect(crab.skin == "test" and crab.clone().skin == "test" and Battle.unpack(bytes_to_var(var_to_bytes(one.pack()))).by_id(crab.id).skin == "test", "it survives a break and the way to a friend")
	var plain := one.clone()
	plain.by_id(crab.id).skin = ""
	expect(plain.checksum() == one.checksum(), "the rules do not know about it")
	var bone := Coat.surface("Bone", "crab", 0, "test") as ShaderMaterial
	var paint := Coat.surface("Paint", "crab", 0, "test") as ShaderMaterial
	var usual := Coat.surface("Paint", "crab", 0) as ShaderMaterial
	expect(bone.get_shader_parameter("base") == Color("f0b440") and (Coat.surface("Bone", "crab", 0) as ShaderMaterial).get_shader_parameter("base") != Color("f0b440"), "only the one who wears it looks different")
	expect(paint.get_shader_parameter("base") == usual.get_shader_parameter("base") and is_equal_approx(paint.get_shader_parameter("rough"), 0.9), "the colour of the team stays")
	# A coat may also be another body altogether.
	Skins.list = {"body": {"kind": "crab", "model": "lobster", "scale": 0.5, "claw": BorgActor.CLAW.lobster, "mark": Coat.MARK.lobster}}
	var usual_one := BorgActor.new()
	var other_one := BorgActor.new()
	for one_of in [usual_one, other_one]:
		root.add_child(one_of)
		one_of.setup("crab", 0, 0, false, "body" if one_of == other_one else "")
		one_of.plant_all()
	expect(other_one.kind == "crab" and other_one.size == 0.5 and other_one.claw == BorgActor.CLAW.lobster and usual_one.claw == BorgActor.CLAW.crab, "a body of its own brings its own measures")
	expect(other_one.legs.size() > 0 and other_one.lengths != usual_one.lengths and other_one.mounts.size() == 2, "it stands on its own legs and carries modules")
	usual_one.free()
	other_one.free()
	Skins.list = {}
	Skins.owned = []
