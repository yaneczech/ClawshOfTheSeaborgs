extends SceneTree

var failures := 0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)

func keys(events: Array[Dictionary], battle: Battle) -> Array:
	return BattleView.rare_candidates(events, battle).map(func(note): return note.rare)

func _initialize() -> void:
	var battle := Battle.new()
	for kind in ["lobster", "crab", "boxer", "fiddler", "charger"]:
		var unit := Borg.new()
		unit.id = battle.units.size() + 1
		unit.kind = kind
		battle.units.append(unit)
	var turn: Array[Dictionary] = [{"type": "turn", "side": 0}]
	var loss: Array[Dictionary] = [{"type": "tear", "id": 1, "slot": "claw"}]
	var punch: Array[Dictionary] = [{"type": "attack", "id": 3, "weapon": "base", "how": "punch", "victim": 2}, {"type": "hurt", "id": 2, "amount": 1}]
	expect(keys(turn, battle) == ["crusty", "sebastian", "dory"], "turn references match the crew")
	expect(keys(loss, battle) == ["zoidberg"], "lost claw")
	expect(keys([{"type": "tear", "id": 1, "slot": "back"}], battle).is_empty(), "back module is not a claw")
	expect(keys([{"type": "snap", "id": 2}], battle) == ["krabs"], "crab finds module")
	expect(keys([{"type": "snap", "id": 1}], battle).is_empty(), "other species cannot make Krabs joke")
	expect(keys(punch, battle) == ["clown", "law"], "boxer lands punch")
	expect(BattleView.rare_candidates(punch, battle)[0].index == 1, "punch reference follows damage")
	expect(keys([punch[0]], battle).is_empty(), "no hit, no punch joke")
	expect(keys([{"type": "attack", "id": 1, "weapon": "bang", "how": "snip", "victim": 2}], battle) == ["ariel"], "bang")
	expect(keys([{"type": "attack", "id": 1, "weapon": "claw", "how": "harpoon", "victim": 2}, punch[1]], battle) == ["nemo"], "harpoon hit")
	expect(keys([{"type": "attack", "id": 4, "weapon": "base", "how": "slap", "victim": 2}, punch[1]], battle) == ["dance"], "fiddler attack")
	expect(keys([{"type": "attract", "id": 1, "victim": -1, "slot": "claw"}], battle) == ["magnet"], "magnet collects loose module")
	expect(keys([{"type": "stuck", "id": 1}], battle) == ["anemone"], "anemone")
	var crab := battle.by_id(2)
	var rival := battle.by_id(3)
	rival.team = 1
	rival.pos = Vector2i.ZERO
	var retreat: Array[Dictionary] = [{"type": "walk", "id": crab.id, "how": "walk", "path": [Vector2i(1, 0), Vector2i(2, 0)]}]
	expect(keys(retreat, battle) == ["sideways"], "crab escapes an adjacent rival")
	expect(keys([{"type": "walk", "id": 1, "how": "fly", "path": [Vector2i.ZERO, Vector2i(1, 0)]}], battle) == ["houston"], "rocket flight")
	battle.by_id(1).alive = false
	expect(keys([{"type": "fall", "id": 1}], battle) == ["depth"], "falling crew member can speak before sinking")
	battle.by_id(1).alive = true
	battle.winner = 0
	expect(keys([{"type": "victory", "id": 2}], battle) == ["barnacle"], "winner says the victory reference")
	expect(keys([{"type": "victory", "id": 3}], battle).is_empty(), "loser cannot say the victory reference")
	var view := BattleView.new()
	view.battle = battle
	view.hud = BattleHud.new()
	for language in ["cs", "en"]:
		Words.talk(language)
		expect(view.rare_chatter(loss, 0, 0.0).line == Words.QUIPS.rare.zoidberg, "localized reference " + language)
	expect(view.rare_chatter(loss, 0, BattleView.RARE_CHANCE).is_empty(), "rare probability threshold")
	view.rare_next_at = BattleView.RARE_INTERVAL_MS
	expect(view.rare_chatter(loss, BattleView.RARE_INTERVAL_MS - 1, 0.0).is_empty(), "45-second cooldown")
	expect(not view.rare_chatter(loss, BattleView.RARE_INTERVAL_MS, 0.0).is_empty(), "cooldown expires")
	view.rare_shown.zoidberg = true
	expect(view.rare_chatter(loss, 999999, 0.0).is_empty(), "reference cannot repeat during match")
	view.hud.stand_in.free()
	view.hud.free()
	view.terrain.lines.free()
	for node in [view.terrain, view.fx, view.toys, view.crowd]: node.free()
	view.free()
	print("RARE QUIPS ", "PASS" if failures == 0 else "FAILED")
	quit(mini(failures, 1))
