extends SceneTree
## How often a side wins with each animal, module and on each floor. Random crews on both sides.
## GAMES=100 FROM=0 Godot --headless --path . -s res://game/tests/balance.gd
const Bot := preload("res://game/tests/bot.gd")
func _initialize() -> void:
	var games := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 60
	var from := int(OS.get_environment("FROM"))
	for number in range(from, from + games):
		var rng := RandomNumberGenerator.new()
		rng.seed = 77000 + number
		var crews := [LevelGen.random_crew(rng), LevelGen.random_crew(rng)]
		var biome: String = OS.get_environment("BIOME") if OS.has_environment("BIOME") else Defs.BIOMES.keys()[number % 4]
		var b := LevelGen.match_for_two(5000 + number, 2, (number / 4) % 2, crews, biome)
		var acts := 0
		while b.winner < 0 and acts < 600:
			Bot.obey(b, Bot.think(b, rng, 1.0))
			b.log.clear()
			acts += 1
		for who in 2:
			var won := 0.5 if b.winner == 2 else float(b.winner == who)
			for one in crews[who]:
				print("ROW kind ", one.kind, " ", won)
				print("ROW module ", one.module, " ", won)
			if who == b.first: print("ROW first ", biome, " ", won)
		print("ROW rounds ", biome, " ", b.round_no)
	quit()
