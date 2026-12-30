extends SceneTree
## How often a side wins with each animal, module and on each floor. Random crews on both sides.
## GAMES=100 FROM=0 Godot --headless --path . -s res://game/tests/balance.gd
func _initialize() -> void:
	var games := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 60
	var from := int(OS.get_environment("FROM"))
	# MODE=duel or another one of Defs.MODES for two.
	var mode := OS.get_environment("MODE") if OS.has_environment("MODE") else "match"
	var size: int = Defs.MODES[mode].crew
	var spares: int = Defs.MODES[mode].get("spares", 0)
	for number in range(from, from + games):
		var rng := RandomNumberGenerator.new()
		# PAIR=1: every two games have the same crews and the same board, only the other side starts.
		var pair := OS.get_environment("PAIR") == "1"
		rng.seed = 77000 + (number / 2 if pair else number)
		var crews := [LevelGen.random_crew(rng, size, spares), LevelGen.random_crew(rng, size, spares)]
		# WITH=scampi: somebody who has to be earned takes the first place of one crew.
		if OS.has_environment("WITH"): crews[number % 2][0].kind = OS.get_environment("WITH")
		var biome: String = OS.get_environment("BIOME") if OS.has_environment("BIOME") else Defs.BIOMES.keys()[number % Defs.BIOMES.size()]
		var b := LevelGen.make({"seed": 5000 + (number / 2 if pair else number), "game": 2, "mode": mode, "first": number % 2 if pair else (number / Defs.BIOMES.size()) % 2, "crews": crews, "biome": biome})
		var acts := 0
		while b.winner < 0 and acts < 600:
			Brain.obey(b, Brain.think(b, rng, 1.0))
			b.log.clear()
			acts += 1
		for who in 2:
			var won := 0.5 if b.winner == Battle.DRAW else float(b.winner == who)
			for one in crews[who]:
				print("ROW kind ", one.kind, " ", won)
				print("ROW module ", one.module, " ", won)
				if one.kind == OS.get_environment("WITH"): print("ROW with ", one.module, " ", won); print("ROW on ", biome, " ", won); print("ROW starts ", who == b.first, " ", won)
			if who == b.first: print("ROW first ", biome, " ", won)
		if b.winner < 0: print("ROW unfinished ", biome, " 1")
		print("ROW rounds ", biome, " ", b.round_no)
	quit()
