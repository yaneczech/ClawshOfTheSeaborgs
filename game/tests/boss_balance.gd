extends SceneTree
## Paired matches on all four biomes; both teams take the starting side once.
## MODE=match|score|hill FROM=0 GAMES=96 Godot --headless --path . -s res://game/tests/boss_balance.gd
func _initialize() -> void:
	var start := int(OS.get_environment("FROM"))
	var many := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 96
	var mode := OS.get_environment("MODE") if OS.has_environment("MODE") else "match"
	var claws := Defs.MODULES.keys().filter(func(k): return Defs.slot(k) == "claw")
	var backs := Defs.MODULES.keys().filter(func(k): return Defs.slot(k) == "back")
	for number in range(start, start + many):
		var rng := RandomNumberGenerator.new()
		rng.seed = 77000 + number
		var normal := LevelGen.random_crew(rng)
		var ordinary := LevelGen.random_crew(rng)
		var giant := {"kind": "giant", "module": claws[rng.randi_range(0, claws.size() - 1)], "spares": [backs[rng.randi_range(0, backs.size() - 1)]]}
		var recruited := [giant, ordinary[2]]
		var biome: String = Defs.BIOMES.keys()[number % Defs.BIOMES.size()]
		for side in 2:
			var crews := [recruited, normal] if side == 0 else [normal, recruited]
			var battle := LevelGen.make({"seed": 5000 + number, "game": 2, "mode": mode, "first": 0, "crews": crews, "biome": biome})
			rng.seed = 88000 + number
			var acts := 0
			while battle.winner < 0 and acts < 600:
				Brain.obey(battle, Brain.think(battle, rng, 1.0))
				battle.log.clear()
				acts += 1
			print("ROW ", mode, " ", number, " ", biome, " ", side, " ", battle.winner, " ", battle.round_no, " ", acts)
	quit()
