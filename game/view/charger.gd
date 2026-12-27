class_name Charger
extends Node3D
## A power station with three cells. Every hit switches one off.

var unit_id := -1
var side := 0
var model: Node3D
var meshes: Array[MeshInstance3D] = []
var shake := 0.0
var time := randf() * 5.0
var lit := 3

func setup(new_side: int, flag := -1) -> void:
	side = new_side
	model = Coat.model("charger")
	add_child(model)
	meshes = Coat.dress(model, "charger", side)
	Coat.spray(model.find_child("Body", true, false), "Paint", Coat.marked("Paint", "charger", side, 3, Coat.MARK.charger[1], Coat.MARK.charger[2], flag))
	show_life(3)

func show_life(hp: int) -> void:
	lit = hp
	for i in 3:
		var cell := model.find_child("Cell%d" % i, true, false) as MeshInstance3D
		cell.set_instance_shader_parameter("glow", 0.5 if i < hp else 0.0)
		cell.set_instance_shader_parameter("fade_out", 0.0 if i < hp else 1.0)

func flash(color: Color, strength := 1.0) -> void:
	shake = 1.0
	for mesh in meshes: mesh.set_instance_shader_parameter("flash_color", color)
	create_tween().tween_method(func(v: float):
		for mesh in meshes: mesh.set_instance_shader_parameter("flash", v), strength, 0.0, 0.3)

func recoil(_way: Vector3) -> void: shake = 1.0

func _process(delta: float) -> void:
	time += delta
	shake = move_toward(shake, 0.0, delta * 2.5)
	model.rotation = Vector3(sin(time * 60.0), 0, cos(time * 53.0)) * 0.05 * shake
	var beacon := model.find_child("Beacon", true, false) as MeshInstance3D
	# A dying station stutters.
	var beat := 0.55 + 0.25 * sin(time * 2.4)
	if lit == 1: beat = 0.9 if fmod(time * 3.1, 1.0) < 0.35 else 0.05
	if lit == 0: beat = 0.0
	beacon.set_instance_shader_parameter("glow", beat)

func die() -> void:
	show_life(0)
	var tween := create_tween()
	tween.tween_property(self, "rotation", Vector3(0.25, 0, -1.25), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	tween.parallel().tween_property(self, "position:y", position.y - 0.15, 0.7)
	tween.tween_interval(0.5)
	tween.tween_property(self, "position:y", position.y - 1.8, 1.2).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
