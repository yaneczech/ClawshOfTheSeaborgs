extends SceneTree
## Still pictures of all floors from fixed places, to compare the look before and after a change.
## OUT=/dir Godot --path . -s res://game/tests/look.gd
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	Engine.time_scale = 0.0
	for biome in ["reef", "vents", "garden", "wreck"]:
		var battle := LevelGen.make({"seed": 4242, "game": 2, "mode": "match", "biome": biome, "first": 0, "crews": [[{"kind": "crab", "module": "saw"}], [{"kind": "lobster", "module": "eel"}]]})
		var stage := Stage.new()
		root.add_child(stage)
		stage.mood(biome)
		stage.motes.visible = false
		var terrain := BoardTerrain.new()
		root.add_child(terrain)
		terrain.build(battle, 77)
		for close in 2:
			stage.look_from(Vector3(0, 0, -0.25) if close == 0 else Vector3(-5, 0, -4), 27.0 if close == 0 else 11.0, 52.0, 0.0, true)
			for i in 6: await process_frame
			root.get_texture().get_image().save_png("%s/%s%d.png" % [OS.get_environment("OUT"), biome, close])
		stage.free()
		terrain.free()
	quit()
