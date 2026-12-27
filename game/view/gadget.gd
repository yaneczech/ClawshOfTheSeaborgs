class_name Gadget
extends Node3D
## A module: worn, flying or lying on the sea floor, it is always the same thing.

const WORN := {"claw": 1.10, "back": 0.90}      # a bit too big for their owners, but whose back it is has to stay visible
const LYING := 0.98          # on the floor and in flight they are a bit bigger, so that they can be told apart
## Where it works: fire, sparks, bubbles and the shell leave from here, and the rocket burns there.
const MUZZLE := {"saw": Vector3(1.28, 0, 0), "harpoon": Vector3(1.02, 0, 0), "magnet": Vector3(1.04, 0, 0), "bubble": Vector3(1.22, 0.24, 0), "hammer": Vector3(0.90, 0, 0),
	"torch": Vector3(1.22, 0, 0), "eel": Vector3(1.28, 0, 0), "mortar": Vector3(0.86, 0.42, 0), "catapult": Vector3(1.10, 0, 0), "plunger": Vector3(0.71, 0, 0), "rocket": Vector3(-0.42, 0.14, 0), "propeller": Vector3(-0.12, 0.45, 0)}
const SHAFT := Vector3(-0.6157, 0.7880, 0)       # what the blades of the propeller turn around
const BEAT := Vector3(-0.2419, 0.9703, 0)       # where the cones of the bass box move
const SWING := 2.3           # how far the shovel goes up and back
const SPEAR := Vector2(0.45, 1.46)              # tail and tip of the spear in the harpoon
const BELL := Vector2(0.56, 1.23)              # the end of the rod and the lip of the plunger
var kind := ""
var number := 0
var chain: Node3D
var spear: Node3D
var blades: Node3D
var coil: Node3D
var scoop: Node3D
var cones: Node3D
var cup: Node3D
var sprung := 0.0            # how far the spring is out; below zero it is pressed
var running := 0.0           # chainsaw and propeller
var time := randf() * 9.0
var blade_turn := 0.0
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
	blades = model.find_child("Blades", true, false)
	coil = model.find_child("Coil", true, false)
	scoop = model.find_child("Scoop", true, false)
	cones = model.find_child("Cones", true, false)
	cup = model.find_child("Cup", true, false)
	return self

## The kicks of cheer.wav in seconds: two bars at 145 beats a minute, and the last one is the big one.
const KICKS := [0.0, 0.83, 1.66, 2.49, 3.11, 3.32]

var kick := KICKS.size()        # the next one
var cheer_from := 0
var finale: Callable

## The cones dance to it, by the real clock: a hard blow slows the game down, but not the song.
func cheer(last: Callable) -> void:
	cheer_from = Time.get_ticks_msec()
	kick = 0
	finale = last

func dance(delta: float) -> void:
	running = move_toward(running, 0.0, delta / maxf(Engine.time_scale, 0.01) * 2.6)
	if kick >= KICKS.size() or Time.get_ticks_msec() - cheer_from < KICKS[kick] * 1000.0: return
	running = 1.0 if kick in [0, KICKS.size() - 1] else 0.6
	kick += 1
	if kick == KICKS.size(): finale.call()

## The shovel is pressed down under somebody, and waits.
func press(seconds: float) -> void:
	create_tween().tween_property(self, "sprung", -0.45, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

## The catch lets go: over the head, and slowly back into the bed.
func release() -> void:
	var tween := create_tween()
	tween.tween_property(self, "sprung", 1.0, 0.17).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.14)
	tween.tween_property(self, "sprung", 0.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)

func is_claw() -> bool: return Defs.slot(kind) == "claw"

func is_supply() -> bool: return Defs.slot(kind) == "use"

func muzzle() -> Vector3: return global_transform * (MUZZLE.get(kind, Vector3(0, 0.22, 0)) as Vector3)

## Where to grab it.
func middle() -> Vector3: return Vector3(0.55, 0, 0) if is_claw() else Vector3(0, 0.22, 0)

## Pose on the floor: long things lie, heavy things stand crooked.
func rest() -> void:
	resting = true
	running = 0.0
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
	# A beat all the time, so that it is clear what this is; `running` is the loud one.
	if cones != null:
		dance(delta)
		cones.position = BEAT * ((exp(-fmod(time, 0.55) * 9.0) * 0.010 if not resting else 0.0) + running * 0.045)
	if coil != null:
		# The arm turns on its shaft, and the springs on it turn half as far.
		scoop.rotation.z = SWING * (sprung if sprung > 0.0 else sprung * 0.12)
		coil.rotation.z = scoop.rotation.z * 0.5
	if blades != null and not resting: blades.basis = Basis(SHAFT, blade_turn)
	if blades != null: blade_turn = fmod(blade_turn + delta * lerpf(1.2, 19.0, running), TAU)
	if kind == "battery":
		var pulse := 0.8 + 0.35 * sin(time * 3.0)
		for mesh in meshes: mesh.set_instance_shader_parameter("glow", pulse)
