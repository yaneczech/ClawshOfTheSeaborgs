class_name BorgActor
extends Node3D
## A living crustacean: planted feet, legs solved from the ground up, and a body
## whose every joint keeps moving a little on its own.

const SCALE := {"crab": 0.70, "shrimp": 0.74, "lobster": 0.67, "hermit": 0.74, "boxer": 0.72, "fiddler": 0.78, "crayfish": 0.74, "isopod": 0.84, "spiny": 0.68, "scampi": 0.70, "giant": 0.70}
## How the big claw is turned (yaw, roll) in source/build_models.py; the thumb swings in that plane.
const CLAW := {"crab": Vector2(-17, 24), "lobster": Vector2(-10, 18), "shrimp": Vector2(-14, 34), "hermit": Vector2(-14, 26), "boxer": Vector2(0, 0), "fiddler": Vector2(-24, 38), "crayfish": Vector2(-12, 24), "isopod": Vector2(-10, 18), "spiny": Vector2.ZERO, "scampi": Vector2(-7, 20), "giant": Vector2(-14, 20)}

const LANCE := Vector3(0.993, 0.099, -0.070)      # the same way as LANCE in source/crew.py; the point slides along it

const SOAP := preload("res://game/shaders/soap.gdshader")

class Leg:
	var hip := Vector3.ZERO
	var rest := Vector3.ZERO
	var planted := Vector3.ZERO
	var from := Vector3.ZERO
	var time := 1.0
	var pair := 0
	var bones: Array[MeshInstance3D] = []

var kind := ""
var side := 0
var unit_id := -1
var ground: Callable = func(_x, _z): return 0.0
var rig: Node3D
var body: Node3D
var parts := {}
var rest_pose := {}
var legs: Array[Leg] = []
var lengths := Vector3.ONE
var size := 1.0
var claw := Vector2.ZERO        # how the big claw is turned, see CLAW
var bulk := 1.0              # a boss is bigger than its kin
var meshes: Array[MeshInstance3D] = []
var mounts := {}                  # "claw" and "back" -> where a module sits
var gadgets := {}                 # what sits there
var airborne := false
var dead := false
var naked := false
var time := randf() * 10.0
var yaw := 0.0
var yaw_target := 0.0
var crabwise := 0.0               # a crab walks with its side ahead
var lean := Vector3.ZERO          # x roll, y lift, z pitch
var lean_target := Vector3.ZERO
var lunge := 0.0                  # along facing
var jaw := 0.0                    # 1 = wide open
var swing := 0.0                  # left claw: 1 raised, -1 slammed
var thrust := 0.0                 # right arm with the module
var curl := 0.0                   # tail
var cover := 0.0                  # hides what the shorts do not
var tremble := 0.0
var last_position := Vector3.ZERO
var speed := 0.0
var brace_amount := 0.0
var bracing := false
var thumb_axis := Vector3.UP
var gaze := Vector2.ZERO
var tired := 0.0:                 # has done its share this turn
	set(value):
		if value == tired: return
		tired = value
		shader_value("fade_out", tired)
var gaze_goal := Vector2.ZERO
var motion: Tween
var gesture: Tween
var soap: MeshInstance3D

## The side is the colour, the flag the sign on it; whoever looks to the left has it turned round.
func setup(new_kind: String, new_side := 0, flag := -1, left := new_side % 2 == 1, skin := "") -> void:
	kind = new_kind
	side = new_side
	size = Skins.shape(skin, "scale", SCALE[kind]) * bulk
	claw = Skins.shape(skin, "claw", CLAW[kind])
	rig = Coat.model(Skins.model(kind, skin))
	rig.scale = Vector3.ONE * size
	add_child(rig)
	meshes = Coat.dress(rig, kind, side, skin)
	for mesh in meshes:
		parts[String(mesh.name)] = mesh
		rest_pose[String(mesh.name)] = mesh.transform
		mesh.set_instance_shader_parameter("pivot", to_rig(mesh).origin)
	body = parts["Body"]
	var mark: Array = Skins.shape(skin, "mark", Coat.MARK.get(kind, Coat.MARK.crab))
	if kind == "giant":      # he has the name of the company there
		for label in ["Paint", "Guard"]: Coat.spray(parts["Shell"], label, Coat.inked(Coat.surface(label, kind, side), side))
	else: Coat.spray(parts["Shell"], "Paint", Coat.marked("Paint", kind, side, mark[0], mark[1], mark[2], flag, left, skin))
	if kind not in ["boxer", "fiddler", "isopod", "spiny"]:       # a club, a wall of loudspeakers, a vice and a lance
		var lid := lid_middle()
		Coat.spray(parts["ClawL"], "Guard", Coat.marked("Guard", kind, side, 5, Vector4(lid.x, lid.z, lid.y, 0.0), 0.5, flag, left, skin))
	parts["Shorts"].visible = false
	var angle := Vector2(deg_to_rad(claw.x), deg_to_rad(claw.y))
	thumb_axis = Vector3(sin(angle.y) * sin(angle.x), cos(angle.y), sin(angle.y) * cos(angle.x))
	for index in 20:
		var hip := rig.find_child("Hip_%d" % index, true, false) as Node3D
		if hip == null: break
		var leg := Leg.new()
		leg.hip = hip.position
		leg.rest = (rig.find_child("Foot_%d" % index, true, false) as Node3D).position
		leg.pair = (index / 2 + index % 2) % 2
		for label in ["Femur", "Tibia", "Nipper" if index < 4 and parts.has("Nipper") else "Tarsus"]: leg.bones.append(clone_part(label))      # the langoustine has tweezers on the first two pairs
		legs.append(leg)
	# The marker is stored as (femur, tibia, tarsus) in Blender axes.
	var measure: Vector3 = (rig.find_child("Lengths", true, false) as Node3D).position
	lengths = Vector3(measure.x, -measure.z, measure.y)
	for label in ["Femur", "Tibia", "Tarsus", "Nipper"]: if parts.has(label): parts[label].visible = false
	for entry in [["claw", "MountClaw", "ArmR"], ["back", "MountBack", "Shell"]]:
		var mount := Node3D.new()
		var holder: Node3D = parts[entry[2]]
		holder.add_child(mount)
		mount.position = to_rig(holder).affine_inverse() * (rig.find_child(entry[1], true, false) as Node3D).position
		mounts[entry[0]] = mount
	if kind == "giant": mounts.back.scale = Vector3.ONE * 0.8      # a tool on his back leaves the writing uncovered
	last_position = position

## Middle of the painted plate on the big claw (x, z) and in y how wide the sign on it may be.
## The thumb sits on its hinge at the front corner of the palm, see claw() in source/crew.py.
func lid_middle() -> Vector3:
	var wrist := to_rig(parts["ClawL"]).origin
	var hinge := to_rig(parts["ThumbL"]).origin - wrist
	var ahead := Vector3(cos(deg_to_rad(claw.x)), 0, -sin(deg_to_rad(claw.x)))
	var long := hinge.dot(ahead)
	var at := wrist + ahead * long * 0.76
	return Vector3(at.x, minf((hinge - ahead * long).length() * 2.6, long * 0.52), at.z)

func to_rig(node: Node3D) -> Transform3D:
	var frame := Transform3D.IDENTITY
	var step := node
	while step != null and step != rig:
		frame = step.transform * frame
		step = step.get_parent() as Node3D
	return frame

func clone_part(label: String) -> MeshInstance3D:
	var copy := (parts[label] as MeshInstance3D).duplicate() as MeshInstance3D
	copy.top_level = true
	copy.visible = true
	copy.set_instance_shader_parameter("pivot", Vector3(randf() * 3.0, 0.45, randf() * 3.0))
	add_child(copy)
	meshes.append(copy)
	return copy

func shader_value(label: String, value: Variant) -> void:
	for mesh in meshes: mesh.set_instance_shader_parameter(label, value)

# --- modules -------------------------------------------------------------------

func wear(slot: String, gadget: Gadget) -> void:
	gadgets[slot] = gadget
	if gadget.get_parent() != null: gadget.reparent(mounts[slot], false)
	else: mounts[slot].add_child(gadget)
	gadget.position = Vector3.ZERO
	gadget.rotation = Vector3.ZERO
	gadget.worn()

## Lets go of a module where it is; the caller sends it flying.
func drop(slot: String, under: Node3D) -> Gadget:
	var gadget: Gadget = gadgets.get(slot)
	if gadget == null: return null
	gadgets.erase(slot)
	gadget.reparent(under, true)
	return gadget

func mount_point(slot: String) -> Vector3: return mounts[slot].global_position

## Middle of the module, for icons and sparks.
func gadget_point(slot: String) -> Vector3:
	return mounts[slot].global_transform * (Vector3(0.55, 0, 0) if slot == "claw" else Vector3(0, 0.22, 0))

## Where what it holds does its work.
func muzzle() -> Vector3: return gadgets.claw.muzzle() if gadgets.has("claw") else gadget_point("claw")

func claw_point() -> Vector3: return (parts["ThumbL"] as Node3D).global_transform * Vector3(0.32, 0.05, 0)

# --- standing and walking --------------------------------------------------------

func plant_all() -> void:
	last_position = position
	for leg in legs:
		leg.planted = foothold(leg, Vector3.ZERO)
		leg.time = 1.0

func foothold(leg: Leg, ahead: Vector3) -> Vector3:
	var at := position + Basis(Vector3.UP, yaw + crabwise) * (leg.rest * size) + ahead
	at.y = ground.call(at.x, at.z)
	return at

func face(dir: int, instant := false) -> void:
	yaw_target = Hex.angle(dir)
	if instant: yaw = yaw_target

func face_point(at: Vector3) -> void: yaw_target = atan2(-(at.z - position.z), at.x - position.x)

func _process(delta: float) -> void:
	if rig == null or not is_visible_in_tree(): return
	delta = minf(delta, 0.05)
	time += delta
	var travel := position - last_position
	last_position = position
	speed = lerpf(speed, Vector2(travel.x, travel.z).length() / maxf(delta, 0.0001), 1.0 - exp(-delta * 18.0))
	var turn := wrapf(yaw_target - yaw, -PI, PI)
	yaw += turn * (1.0 - exp(-delta * 13.0))
	var sideways := kind in ["crab", "giant"] and speed > 0.8 and not airborne
	crabwise = lerpf(crabwise, PI * 0.42 if sideways else 0.0, 1.0 - exp(-delta * 11.0))
	brace_amount = move_toward(brace_amount, 1.0 if bracing else 0.0, delta * 5.0)
	lean = lean.lerp(lean_target, 1.0 - exp(-delta * 16.0))
	var breathe := sin(time * 2.1) * 0.012
	var gait := sin(time * 26.0) * minf(speed * 0.008, 0.024)
	rig.rotation = Vector3(0, yaw + crabwise, 0)
	rig.position = Basis(Vector3.UP, yaw) * Vector3(lunge, 0, 0)
	rig.position.y = breathe + gait + lean.y - brace_amount * 0.11
	if soap != null: rig.position.y += 0.22 + sin(time * 1.8) * 0.06
	if tremble > 0.0: rig.position += Vector3(sin(time * 71.0), 0, cos(time * 83.0)) * 0.018 * tremble
	var tip := Basis.from_euler(Vector3(lean.x + sin(time * 1.1) * 0.010, 0, lean.z + sin(time * 13.0) * 0.02 * minf(speed, 1.0)))
	body.transform = Transform3D(tip * rest_pose["Body"].basis, rest_pose["Body"].origin)
	pose_details(delta)
	pose_legs(delta, travel)

func twist(label: String, basis: Basis) -> void:
	if parts.has(label): parts[label].transform = rest_pose[label] * Transform3D(basis, Vector3.ZERO)

func pose_details(delta: float) -> void:
	# Eyes dart about, each on its own; a crustacean never looks at just one thing.
	if randf() < delta * 0.7: gaze_goal = Vector2(randf_range(-0.5, 0.5), randf_range(-0.30, 0.25))
	gaze = gaze.lerp(gaze_goal, 1.0 - exp(-delta * 9.0))
	var duck := 0.9 * exp(-fmod(time, 6.3) * 9.0) + tremble * 0.7 + brace_amount * 0.55
	twist("EyeL", Basis.from_euler(Vector3(gaze.x * 0.6, gaze.x, gaze.y - duck * 0.8)))
	twist("EyeR", Basis.from_euler(Vector3(-gaze.x * 0.3, -gaze.x * 0.5 + sin(time * 0.7) * 0.25, -gaze.y * 0.5 - duck * 0.5)))
	for s in [1.0, -1.0]:
		var tag := "L" if s > 0 else "R"
		twist("Antenna" + tag, Basis.from_euler(Vector3(sin(time * 1.3 + s) * 0.10 - s * lean.x, sin(time * 0.9 + s * 2.0) * 0.16 * s - s * minf(speed, 3.0) * 0.05, sin(time * 1.7 + s * 1.3) * 0.10 + minf(speed, 3.0) * 0.08)))
		twist("Mouth" + tag, Basis.from_euler(Vector3(s * 0.10 * sin(time * 7.0 + s), s * 0.22 * sin(time * 5.0), 0.16 * sin(time * 6.0 + s * 1.5))))
	var idle := maxf(0.0, sin(time * 0.8) - 0.75) * 0.8
	var guard := brace_amount * 0.5
	# The fiddler cannot stand still without waving at somebody.
	var wave := idle * (0.7 + 0.5 * sin(time * 7.0)) * (1.0 - tired) if kind == "fiddler" else 0.0
	twist("ArmL", Basis.from_euler(Vector3(0, -cover * 0.9 - guard * 0.7 + swing * 0.20, sin(time * 1.4) * 0.03 + wave + swing * 0.55 + guard * 0.3 - cover * 0.2)))
	twist("ClawL", Basis.from_euler(Vector3(0, -cover * 0.8 - guard * 0.5 + sin(time * 1.1) * 0.03, swing * 0.35 + sin(time * 1.7) * 0.02)))
	# The boxer holds its forearm folded up in a guard; a punch throws the club forward and down.
	if kind == "boxer": twist("ThumbL", Basis(Vector3.BACK, jaw * (0.45 if jaw > 0.0 else 1.45) + sin(time * 2.3) * 0.05 + idle * 0.12))
	elif kind == "spiny": parts["ThumbL"].transform = rest_pose["ThumbL"].translated_local(LANCE * (jaw * 0.50 + sin(time * 1.9) * 0.012 + idle * 0.10))
	else: twist("ThumbL", Basis(thumb_axis, -(0.10 + jaw * 0.62 + idle * 0.5)))
	twist("ArmR", Basis.from_euler(Vector3(0, cover * 1.1 + guard * 0.7 + sin(time * 0.9) * 0.02, sin(time * 1.2 + 1.0) * 0.025 + thrust * 0.45 + guard * 0.2)))
	for i in 5:
		var flap := sin(time * 1.5 - i * 0.6) * 0.025 + curl * 0.42 + brace_amount * 0.07
		twist("Tail%d" % i, Basis(Vector3.BACK, flap))
	twist("Fan", Basis(Vector3.BACK, sin(time * 1.5 - 3.4) * 0.05 + curl * 0.6))

func pose_legs(delta: float, travel: Vector3) -> void:
	var frame: Transform3D = body.global_transform * rest_pose["Body"].affine_inverse()
	var loose := airborne or dead or soap != null
	var velocity := travel / maxf(delta, 0.0001)
	velocity.y = 0
	var stepping := [false, false]
	for leg in legs:
		if leg.time < 1.0: stepping[leg.pair] = true
	for index in legs.size():
		var leg := legs[index]
		var foot: Vector3
		if loose:
			var kick := Vector3(sin(time * 17.0 + index * 1.9), sin(time * 21.0 + index), 0) * 0.20
			foot = frame * (Vector3(leg.rest.x * 0.8, -0.05, leg.rest.z * 0.72) + kick)
			leg.planted = foot
			leg.time = 1.0
		else:
			var goal := foothold(leg, velocity * 0.055)
			var gap := leg.planted.distance_to(goal)
			if leg.time >= 1.0 and gap > 0.22 * size and (not stepping[1 - leg.pair] or gap > 0.60 * size):
				leg.time = 0.0
				leg.from = leg.planted
				stepping[leg.pair] = true
			if leg.time < 1.0:
				leg.time = minf(1.0, leg.time + delta * maxf(9.0, speed * 7.0))
				leg.planted = leg.from.lerp(goal, smoothstep(0.0, 1.0, leg.time)) + Vector3(0, sin(leg.time * PI) * 0.20 * size, 0)
			foot = leg.planted
		solve(leg, frame * leg.hip, foot)

func solve(leg: Leg, hip: Vector3, foot: Vector3) -> void:
	var a := lengths.x * size
	var b := lengths.y * size
	var out := foot - hip
	out.y = 0
	out = out.normalized() if out.length() > 0.001 else Vector3.RIGHT
	# The last joint stands almost upright on its dagger.
	var ankle := foot + Vector3(0, 0.82, 0) * lengths.z * size - out * lengths.z * size * 0.45
	var to := ankle - hip
	var d := clampf(to.length(), absf(a - b) + 0.01, a + b - 0.004)
	var axis := to.normalized()
	ankle = hip + axis * d
	var pole := Vector3.UP * 1.25 + out * 0.2
	pole = (pole - axis * pole.dot(axis)).normalized()
	var cosine := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var knee := hip + axis * a * cosine + pole * a * sqrt(1.0 - cosine * cosine)
	place(leg.bones[0], hip, knee)
	place(leg.bones[1], knee, ankle)
	place(leg.bones[2], ankle, foot)

func place(piece: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var x := (to - from).normalized()
	var z := x.cross(Vector3.UP)
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK
	piece.global_transform = Transform3D(Basis(x, z.cross(x), z) * size * scale.x, from)

# --- acting ------------------------------------------------------------------

func flash(color := Color(1, 0.9, 0.7), strength := 1.0) -> void:
	shader_value("flash_color", color)
	create_tween().tween_method(func(v): shader_value("flash", v), strength, 0.0, 0.28)

## Only one thing at a time may move the whole animal: a new one ends whatever was going on.
func moving() -> Tween:
	if motion != null: motion.kill()
	airborne = false
	lean_target = Vector3.ZERO
	motion = create_tween()
	return motion

func walk(points: Array, pace := 0.17) -> Tween:
	var tween := moving()
	for index in range(1, points.size()):
		var from: Vector3 = points[index - 1]
		var to: Vector3 = points[index]
		tween.tween_callback(func(): yaw_target = atan2(-(to.z - from.z), to.x - from.x))
		tween.tween_method(func(t: float):
			var at := from.lerp(to, t)
			at.y = ground.call(at.x, at.z)
			position = at, 0.0, 1.0, pace)
	return tween

## Curled up inside the tin, over and over.
func roll(points: Array, pace := 0.11) -> Tween:
	var tween := moving()
	airborne = true
	curl = 0.9
	cover = 0.8
	for index in range(1, points.size()):
		var from: Vector3 = points[index - 1]
		var to: Vector3 = points[index]
		tween.tween_method(func(t: float):
			position = from.lerp(to, t)
			lean = Vector3(0, 0.05, -(index - 1 + t) * TAU * 0.5)
			lean_target = lean, 0.0, 1.0, pace)
	tween.tween_callback(func():
		lean = Vector3.ZERO
		cover = 0.0
		land())
	return tween

## Up, across whatever is below, and down again.
func fly(points: Array, pace := 0.13) -> Tween:
	var tween := moving()
	airborne = true
	yaw_target = atan2(-(points[-1].z - points[0].z), points[-1].x - points[0].x)
	lean_target = Vector3(0, 0, -0.30)
	var stops := points.size() - 1
	tween.tween_method(func(t: float):
		var k := t * stops
		var i := mini(int(k), stops - 1)
		position = (points[i] as Vector3).lerp(points[i + 1], k - i) + Vector3(0, 1.5 * sin(PI * t) ** 0.6, 0), 0.0, 1.0, 0.25 + pace * stops)
	tween.tween_callback(land)
	return tween

## Bends down for a module: the arm goes right into it, or the free claw takes it and puts it on the back.
## After `time` it has to sit.
func pick(slot: String, time: float) -> void:
	if gesture != null: gesture.kill()
	var tween := create_tween()
	gesture = tween
	if slot == "claw":
		tween.tween_property(self, "thrust", -1.0, time * 0.85).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.05, -0.22), 0.02)
		tween.tween_interval(time * 0.15 + 0.03)
		tween.tween_property(self, "thrust", 0.9, 0.13).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.06, 0.18), 0.02)
		tween.tween_interval(0.05)
	else:
		tween.tween_property(self, "swing", -1.0, time * 0.34).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(self, "jaw", 1.2, time * 0.25)
		tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.05, -0.24), 0.02)
		tween.tween_property(self, "jaw", 0.1, time * 0.08)
		tween.tween_property(self, "swing", 2.3, time * 0.36).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.06, 0.16), 0.02)
		tween.tween_interval(time * 0.16)
		tween.tween_property(self, "jaw", 1.1, time * 0.06)
		tween.tween_interval(0.05)
	tween.tween_property(self, "thrust", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for one in ["swing", "jaw"]: tween.parallel().tween_property(self, one, 0.0, 0.24)
	tween.parallel().tween_property(self, "lean_target", Vector3.ZERO, 0.04)

## The bubble stays around its prisoner until something pops it.
func enclose(on: bool) -> void:
	if on == (soap != null): return
	if not on:
		soap.queue_free()
		soap = null
		return
	soap = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.92
	ball.height = 1.70
	soap.mesh = ball
	var m := ShaderMaterial.new()
	m.shader = SOAP
	soap.material_override = m
	soap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(soap)
	soap.position.y = 0.62
	soap.scale = Vector3.ONE * 0.2
	soap.create_tween().tween_property(soap, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func slide(points: Array, pulled := false) -> Tween:
	var tween := moving()
	airborne = true
	lean_target = Vector3(0.15, 0.16, -0.45 if pulled else 0.45)
	curl = 0.8
	jaw = 1.0
	for index in range(1, points.size()):
		var from: Vector3 = points[index - 1]
		var to: Vector3 = points[index]
		tween.tween_method(func(t: float):
			position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.16, 0), 0.0, 1.0, 0.13)
	tween.tween_callback(land)
	return tween

func toss(to: Vector3, height := 1.6, duration := 0.5, spin := 1.0) -> Tween:
	var from := position
	var tween := moving()
	airborne = true
	tween.tween_method(func(t: float):
		position = from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0)
		lean = Vector3(0, 0, t * TAU * spin)
		lean_target = lean, 0.0, 1.0, duration)
	tween.tween_callback(func(): lean = Vector3.ZERO; land())
	return tween

func land() -> void:
	airborne = false
	lean_target = Vector3.ZERO
	lean.y = -0.10
	create_tween().tween_property(self, "curl", 0.0, 0.25)
	create_tween().tween_property(self, "jaw", 0.0, 0.25)
	for leg in legs:
		leg.time = 0.0
		leg.from = leg.planted

## Every attack winds up first, so that everybody sees it coming.
func strike(style: String, turn := 1) -> Tween:
	if gesture != null: gesture.kill()
	var tween := create_tween()
	match style:
		"shove":     # rears up and throws its whole weight behind the claw
			tween.tween_property(self, "lunge", -0.26, 0.20).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "swing", 0.8, 0.18)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.08, 0.30), 0.02)
			tween.tween_property(self, "lunge", 0.44, 0.08).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "swing", -0.35, 0.08)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.02, -0.24), 0.02)
			tween.tween_interval(0.10)
		"blast":     # cocks the pistol, waits, and lets it slam
			tween.tween_property(self, "jaw", 1.5, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tween.parallel().tween_property(self, "swing", 0.30, 0.22)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.05, 0.16), 0.02)
			tween.parallel().tween_property(self, "curl", 0.35, 0.22)
			tween.tween_interval(0.16)
			tween.tween_property(self, "jaw", -0.15, 0.025)
			tween.tween_property(self, "lunge", -0.34, 0.05)
			tween.parallel().tween_property(self, "curl", -0.2, 0.05)
			tween.parallel().tween_property(self, "swing", 0.75, 0.06)
			tween.tween_interval(0.10)
		"plow":      # digs in, then goes through
			tween.tween_property(self, "lunge", -0.40, 0.24).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "swing", 0.9, 0.20)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.10, 0.34), 0.02)
			tween.tween_property(self, "lunge", 0.50, 0.07).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "swing", -0.40, 0.07)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.04, -0.28), 0.02)
			tween.tween_interval(0.12)
		"boom":      # the same as a blast, straight into the floor
			tween.tween_property(self, "jaw", 1.8, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tween.parallel().tween_property(self, "swing", 0.6, 0.30)
			tween.parallel().tween_property(self, "tremble", 1.0, 0.30)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.22, 0.24), 0.02)
			tween.tween_interval(0.10)
			tween.tween_property(self, "jaw", -0.20, 0.03)
			tween.parallel().tween_property(self, "tremble", 0.0, 0.10)
			tween.parallel().tween_property(self, "swing", -0.5, 0.04)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.14, -0.14), 0.02)
			tween.tween_interval(0.16)
		"whirl":     # twice around with both claws out
			var from := yaw_target
			tween.tween_property(self, "swing", 0.7, 0.10)
			tween.parallel().tween_property(self, "jaw", 1.2, 0.10)
			tween.tween_method(func(t: float):
				yaw_target = from + t * TAU * 2.0
				yaw = yaw_target, 0.0, 1.0, 0.46)
			tween.tween_callback(func():
				yaw_target = from
				yaw = from)
		"uppercut":  # down low, then all of it upwards
			tween.tween_property(self, "jaw", 0.9, 0.24).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", -0.24, 0.24)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.16, -0.30), 0.02)
			tween.tween_property(self, "jaw", -1.4, 0.05)
			tween.parallel().tween_property(self, "lunge", 0.34, 0.05)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.26, 0.42), 0.02)
			tween.tween_interval(0.20)
		"kick":      # sits down on its tail and lets go
			tween.tween_property(self, "lunge", -0.22, 0.18).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "curl", 0.7, 0.18)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.10, 0.42), 0.02)
			tween.tween_property(self, "lunge", 0.40, 0.07).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "curl", -0.3, 0.07)
			tween.parallel().tween_property(self, "swing", 0.6, 0.07)
			tween.tween_interval(0.08)
		"tow":       # reverses under it to the beeping, takes hold, and throws it over
			for beep in 3:
				tween.tween_property(self, "lunge", 0.10 + beep * 0.09, 0.10)
				tween.parallel().tween_property(self, "jaw", 0.6 + beep * 0.3, 0.10)
				tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.05, -0.10 - beep * 0.06), 0.02)
				tween.tween_interval(0.11)
			tween.tween_property(self, "jaw", -0.15, 0.05)
			tween.tween_property(self, "swing", 1.7, 0.12).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", -0.30, 0.12)
			tween.parallel().tween_property(self, "curl", 0.9, 0.12)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.12, 0.55), 0.02)
			tween.tween_interval(0.26)
		"press":     # opens the vice, puts it around somebody and lets the pump do the rest
			tween.tween_property(self, "jaw", 1.5, 0.16).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", -0.12, 0.16)
			tween.parallel().tween_property(self, "swing", 0.25, 0.16)
			tween.tween_property(self, "lunge", 0.40, 0.10).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "swing", 0.0, 0.10)
			tween.tween_property(self, "jaw", -0.20, 0.07).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "tremble", 0.8, 0.04)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.04, -0.12), 0.02)
			tween.tween_interval(0.20)
			tween.tween_property(self, "tremble", 0.0, 0.08)
		"lunge":     # a fencer: back, and then everything forward, the lance last
			tween.tween_property(self, "lunge", -0.34, 0.20).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "jaw", -0.5, 0.20)
			tween.parallel().tween_property(self, "swing", 0.45, 0.20)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.30, 0.10), 0.02)
			tween.tween_property(self, "lunge", 1.75, 0.09).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "jaw", 1.0, 0.09)
			tween.parallel().tween_property(self, "swing", -0.05, 0.07)
			tween.parallel().tween_property(self, "curl", -0.3, 0.08)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.55, -0.14), 0.02)
			tween.tween_interval(0.12)
		"skewer":    # rattles, which is a warning, and then goes through all of them
			tween.tween_property(self, "lunge", -0.55, 0.36).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "jaw", -0.7, 0.30)
			tween.parallel().tween_property(self, "tremble", 1.0, 0.20)
			tween.parallel().tween_property(self, "curl", 0.6, 0.30)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.02, 0.06), 0.02)
			tween.tween_interval(0.06)
			tween.tween_property(self, "lunge", 1.85, 0.08).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "tremble", 0.0, 0.05)
			tween.parallel().tween_property(self, "jaw", 1.05, 0.07)
			tween.parallel().tween_property(self, "curl", -0.5, 0.07)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.52, -0.16), 0.02)
			tween.tween_interval(0.30)
		"pinch":     # tweezers: twice shut, the second time with something in them, and away with it
			tween.tween_property(self, "jaw", 1.1, 0.14).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", -0.14, 0.14)
			tween.parallel().tween_property(self, "swing", 0.25, 0.14)
			tween.tween_property(self, "lunge", 0.26, 0.07).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "jaw", -0.15, 0.07)
			tween.tween_property(self, "jaw", 0.7, 0.04)
			tween.tween_property(self, "jaw", -0.20, 0.04)
			tween.tween_property(self, "lunge", -0.22, 0.10).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "swing", 0.8, 0.10)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.06, 0.22), 0.02)
			tween.tween_interval(0.10)
		"hug":       # rises with both arms open
			tween.tween_property(self, "swing", 0.9, 0.24).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "thrust", 0.9, 0.24)
			tween.parallel().tween_property(self, "jaw", 1.7, 0.24)
			tween.parallel().tween_property(self, "cover", -0.55, 0.24)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.14, 0.34), 0.02)
			tween.tween_interval(0.16)
			tween.tween_property(self, "cover", 0.0, 0.20)
		"squeeze":   # and closes them around everybody at once
			tween.tween_property(self, "cover", -0.40, 0.12)
			tween.parallel().tween_property(self, "jaw", 1.2, 0.12)
			tween.tween_interval(0.13)
			tween.tween_property(self, "cover", 0.75, 0.07).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "jaw", -0.20, 0.07)
			tween.parallel().tween_property(self, "curl", -0.5, 0.07)
			tween.parallel().tween_property(self, "tremble", 0.9, 0.04)
			tween.tween_interval(0.24)
			tween.tween_property(self, "tremble", 0.0, 0.08)
			tween.parallel().tween_property(self, "cover", 0.0, 0.20)
		"slap":      # turns away with an open hand, then all the way through
			var ahead := yaw_target
			var side_on := -1.0 if turn == 1 else 1.0
			var spin := func(angle: float):
				yaw_target = ahead + angle
				yaw = yaw_target
			tween.tween_method(spin, 0.0, -0.75 * side_on, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			tween.parallel().tween_property(self, "jaw", 1.1, 0.18)
			tween.parallel().tween_property(self, "swing", 0.45, 0.20)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.06, 0.12), 0.02)
			tween.tween_interval(0.04)
			tween.tween_method(spin, -0.75 * side_on, 0.85 * side_on, 0.12)
			tween.parallel().tween_property(self, "swing", 0.0, 0.10)
			tween.parallel().tween_property(self, "lunge", 0.16, 0.08)
			tween.tween_interval(0.12)
			tween.tween_method(spin, 0.85 * side_on, 0.0, 0.22)
		"clap":      # up on its toes, conducts twice, and brings the whole wall of sound down
			for beat in 2:
				tween.tween_property(self, "swing", 1.3, 0.13).set_ease(Tween.EASE_OUT)
				tween.parallel().tween_property(self, "jaw", 1.5, 0.12)
				tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.20, 0.24), 0.02)
				tween.tween_property(self, "swing", 0.8, 0.08)
				tween.parallel().tween_property(self, "jaw", 0.7, 0.08)
			tween.tween_property(self, "swing", -0.35, 0.05)
			tween.parallel().tween_property(self, "jaw", -0.15, 0.05)
			tween.parallel().tween_property(self, "tremble", 0.8, 0.03)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.10, -0.16), 0.02)
			tween.tween_property(self, "tremble", 0.0, 0.35)
		"snip":
			tween.tween_property(self, "jaw", 1.2, 0.20)
			tween.parallel().tween_property(self, "lunge", -0.20, 0.20).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "curl", 0.5, 0.20)
			tween.tween_property(self, "lunge", 0.46, 0.08).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "curl", -0.25, 0.08)
			tween.tween_property(self, "jaw", -0.12, 0.05)
			tween.tween_interval(0.10)
			tween.tween_property(self, "lunge", 0.12, 0.10)
		"saw":
			tween.tween_property(self, "thrust", 0.9, 0.18)
			tween.parallel().tween_property(self, "lunge", -0.16, 0.18)
			tween.parallel().tween_property(self, "tremble", 0.8, 0.10)
			tween.tween_property(self, "thrust", -0.35, 0.10)
			tween.parallel().tween_property(self, "lunge", 0.34, 0.10)
			tween.tween_interval(0.42)
			tween.parallel().tween_property(self, "tremble", 0.0, 0.42)
		"harpoon":
			tween.tween_property(self, "thrust", 0.12, 0.16)
			tween.parallel().tween_property(self, "lunge", 0.10, 0.16)
			tween.tween_property(self, "lunge", -0.28, 0.05)
			tween.parallel().tween_property(self, "thrust", 0.5, 0.05)
			tween.tween_interval(0.16)
		"plunger":   # leans into it and holds on tight
			tween.tween_property(self, "thrust", 0.10, 0.16)
			tween.parallel().tween_property(self, "lunge", -0.16, 0.16).set_ease(Tween.EASE_OUT)
			tween.tween_property(self, "lunge", 0.12, 0.05)
			tween.tween_interval(0.30)
		"punch":     # the piston: back, and through
			tween.tween_property(self, "jaw", 0.75, 0.16).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", -0.16, 0.16)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.04, 0.16), 0.02)
			tween.tween_property(self, "jaw", -1.25, 0.04)
			tween.parallel().tween_property(self, "lunge", 0.22, 0.05)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.02, -0.20), 0.02)
			tween.tween_interval(0.08)
		"magnet":
			tween.tween_property(self, "thrust", 0.35, 0.16)
			tween.parallel().tween_property(self, "tremble", 0.9, 0.25)
			tween.tween_property(self, "lunge", -0.24, 0.22).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "tremble", 0.0, 0.25)
		"bubble":
			tween.tween_property(self, "thrust", 0.45, 0.20)
			tween.parallel().tween_property(self, "lunge", 0.12, 0.20)
			tween.tween_interval(0.22)
		"catapult":  # low and under
			tween.tween_property(self, "thrust", -0.42, 0.18).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", 0.24, 0.20)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.06, -0.20), 0.02)
			tween.tween_interval(1.2)      # until heave()
		"hammer":    # over the head and down
			tween.tween_property(self, "thrust", 1.25, 0.24).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lunge", -0.18, 0.22)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.08, 0.24), 0.02)
			tween.tween_property(self, "thrust", -0.40, 0.08).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "lunge", 0.36, 0.08)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.03, -0.24), 0.02)
			tween.tween_interval(0.16)
		"torch":
			tween.tween_property(self, "thrust", 0.18, 0.14)
			tween.parallel().tween_property(self, "lunge", 0.14, 0.14)
			tween.tween_property(self, "tremble", 0.45, 0.05)
			tween.tween_interval(0.42)
			tween.tween_property(self, "tremble", 0.0, 0.08)
		"eel":
			# Draws back first, so that the spark has something to leap over; then it is kicked itself.
			tween.tween_property(self, "thrust", 0.20, 0.16)
			tween.parallel().tween_property(self, "lunge", -0.42, 0.18).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "tremble", 1.0, 0.20)
			tween.tween_interval(0.12)
			tween.tween_property(self, "lunge", -0.54, 0.05)
			tween.tween_property(self, "tremble", 0.0, 0.25)
		"mortar":    # looks up, and the kick sits it down
			tween.tween_property(self, "thrust", 0.95, 0.20).set_ease(Tween.EASE_OUT)
			tween.tween_property(self, "lunge", -0.26, 0.05)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, -0.10, 0.18), 0.02)
			tween.tween_interval(0.26)
		"yank":
			tween.tween_property(self, "lunge", -0.36, 0.12).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "lean_target", Vector3(0, 0, 0.30), 0.02)
			tween.tween_interval(0.24)
	tween.tween_property(self, "lunge", 0.0, 0.28).set_trans(Tween.TRANS_BACK)
	for one in ["swing", "thrust", "jaw", "curl"]: tween.parallel().tween_property(self, one, 0.0, 0.28)
	tween.parallel().tween_property(self, "lean_target", Vector3.ZERO, 0.04)
	return tween

## The throw itself: the arm of the catapult does the work, the body goes along with it.
func heave() -> void:
	var tween := moving()
	tween.tween_property(self, "thrust", 0.70, 0.14).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "lunge", -0.24, 0.14)
	tween.parallel().tween_property(self, "lean_target", Vector3(0, 0.10, 0.34), 0.02)
	tween.tween_interval(0.26)
	tween.tween_property(self, "lunge", 0.0, 0.28).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(self, "thrust", 0.0, 0.28)
	tween.parallel().tween_property(self, "lean_target", Vector3.ZERO, 0.04)

func recoil(direction: Vector3) -> void:
	var local := Basis(Vector3.UP, -yaw) * direction
	lean = Vector3(local.z * 0.45, 0.06, -local.x * 0.45)
	var tween := create_tween()
	tween.tween_property(self, "tremble", 1.0, 0.03)
	tween.tween_property(self, "tremble", 0.0, 0.35)

func cheer() -> void:
	var tween := create_tween()
	for index in 4:
		tween.tween_property(self, "lean_target", Vector3(0, 0.22, 0.26), 0.05)
		tween.parallel().tween_property(self, "swing", 1.0, 0.12)
		tween.parallel().tween_property(self, "thrust", 0.9, 0.12)
		tween.parallel().tween_property(self, "jaw", 1.0, 0.10)
		tween.tween_interval(0.10)
		tween.tween_property(self, "lean_target", Vector3.ZERO, 0.05)
		tween.parallel().tween_property(self, "swing", 0.2, 0.12)
		tween.parallel().tween_property(self, "jaw", 0.0, 0.08)
		tween.tween_interval(0.08)
	for one in ["swing", "thrust"]: tween.tween_property(self, one, 0.0, 0.15)

## Over the edge: slowly spinning into the dark.
func sink() -> Tween:
	dead = true
	var from := position
	var tween := moving()
	airborne = true
	tween.tween_method(func(t: float):
		position = from + Vector3(0, 0.35 * sin(minf(t * 4.0, 1.0) * PI) - 5.5 * t * t, 0)
		lean = Vector3(t * 2.4, 0, t * 3.4)
		lean_target = lean, 0.0, 1.0, 1.25)
	tween.tween_callback(queue_free)
	return tween

## Head first into the sand, tail last. It stays there until rise().
const UNDER := 1.5
func dig() -> Tween:
	var from := position
	var tween := moving()
	airborne = true
	tween.tween_property(self, "tremble", 0.8, 0.10)
	tween.parallel().tween_property(self, "swing", -0.6, 0.12)
	tween.tween_method(func(t: float):
		position = from - Vector3(0, UNDER * t * t, 0)
		lean = Vector3(0, 0, -0.95 * minf(t * 2.0, 1.0))
		lean_target = lean, 0.0, 1.0, 0.40)
	return tween

## And out again, a little higher than needed.
func rise(to: Vector3) -> Tween:
	tremble = 0.0
	position = to - Vector3(0, UNDER, 0)
	var tween := moving()
	airborne = true
	tween.tween_method(func(t: float):
		position = to - Vector3(0, UNDER * (1.0 - t), 0)
		lean = Vector3(0, 0, 0.75 * (1.0 - t))
		lean_target = lean
		swing = 0.9 * (1.0 - t), 0.0, 1.0, 0.30).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(func(): lean = Vector3.ZERO; swing = 0.0; land())
	return tween

## The shell pops off. What is left covers itself and leaves the match in a hurry.
func strip() -> MeshInstance3D:
	naked = true
	var shell: MeshInstance3D = parts["Shell"]
	var copy := shell.duplicate(0) as MeshInstance3D
	for child in copy.get_children(): child.queue_free()
	copy.top_level = true
	get_parent().add_child(copy)
	copy.global_transform = shell.global_transform
	shell.visible = false
	parts["Shorts"].visible = true
	for label in parts:
		# Painted plates of the tail go with the shell.
		if String(label).begins_with("Tail") or label == "Fan":
			var mesh: MeshInstance3D = parts[label]
			for index in mesh.mesh.get_surface_count():
				if mesh.mesh.surface_get_material(index).resource_name in ["Paint", "Guard", "Bone"]: mesh.set_surface_override_material(index, Coat.surface("Flesh", kind, side))
	return copy

func flee(points: Array) -> Tween:
	var tween := moving()
	tween.tween_method(func(t: float): lean = Vector3(0, sin(t * PI) * 0.5, 0), 0.0, 1.0, 0.26)
	tween.tween_property(self, "cover", 1.0, 0.16)
	tween.parallel().tween_property(self, "yaw_target", yaw_target + 0.7, 0.08)
	tween.tween_property(self, "yaw_target", yaw_target - 0.7, 0.16)
	tween.tween_interval(0.22)
	for index in range(1, points.size()):
		var from: Vector3 = points[index - 1]
		var to: Vector3 = points[index]
		tween.tween_callback(func(): yaw_target = atan2(-(to.z - from.z), to.x - from.x))
		tween.tween_method(func(t: float):
			var at := from.lerp(to, t)
			position = Vector3(at.x, ground.call(at.x, at.z) + absf(sin(t * PI * 2.0)) * 0.10, at.z), 0.0, 1.0, 0.17)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(queue_free)
	return tween
