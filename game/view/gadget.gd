class_name Gadget
extends Node3D
## A module: worn, flying or lying on the sea floor, it is always the same thing.

const WORN := {"claw": 1.10, "back": 0.90}      # a bit too big for their owners, but whose back it is has to stay visible
const LYING := 0.98          # on the floor and in flight they are a bit bigger, so that they can be told apart
var kind := ""
var number := 0
var chain: Node3D
var spear: Node3D
var running := 0.0           # chainsaw
var time := randf() * 9.0
var resting := false         # lies on the floor
var meshes: Array[MeshInstance3D] = []
var model: Node3D

func setup(new_kind: String, new_number := 0) -> Gadget:
	kind = new_kind
	number = new_number
	model = Coat.model(kind)
	add_child(model)
	meshes = Coat.dress(model, kind)
	chain = model.find_child("Chain", true, false)
	spear = model.find_child("Spear", true, false)
	return self

func is_claw() -> bool: return Defs.slot(kind) == "claw"

func is_supply() -> bool: return Defs.slot(kind) == "use"

## Pose on the floor: long things lie, heavy things stand crooked.
func rest() -> void:
	resting = true
	scale = Vector3.ONE * LYING
	model.position = Vector3(-0.60, 0.16, 0) if is_claw() else Vector3(0, -0.02, 0)
	model.rotation = Vector3(0.12, 0, -0.03) if is_claw() else Vector3(0.10, 0, 0.13)

func worn() -> void:
	resting = false
	scale = Vector3.ONE * WORN[Defs.slot(kind)]
	model.transform = Transform3D.IDENTITY

func flash(color: Color, strength := 1.0) -> void:
	for mesh in meshes: mesh.set_instance_shader_parameter("flash_color", color)
	create_tween().tween_method(func(v: float):
		for mesh in meshes: mesh.set_instance_shader_parameter("flash", v), strength, 0.0, 0.3)

func _process(delta: float) -> void:
	time += delta
	if chain != null:
		# The teeth only have to move by one gap; faster than the eye can count.
		var idle := 0.05 if not resting and fmod(time, 5.0) < 0.5 else 0.0
		var speed := maxf(running, idle)
		chain.position.x = fmod(time * 9.0, 0.096) * speed
		if speed > 0.0: model.rotation.x = sin(time * 90.0) * 0.02 * speed
	if kind == "battery":
		var pulse := 0.8 + 0.35 * sin(time * 3.0)
		for mesh in meshes: mesh.set_instance_shader_parameter("glow", pulse)
