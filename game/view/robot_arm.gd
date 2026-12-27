class_name RobotArm
extends Node3D
## A welding or gripping arm. Give it a point and the joints work themselves out.

const UPPER := 1.30
const FORE := 1.15
const HEAD := 0.42
const DROOP := -1.15         # the head always points steeply down
var turret: Node3D
var upper: Node3D
var fore: Node3D
var head: Node3D
var goal := Vector3.ZERO     # where the tip is, in the world
var rest := Vector3.ZERO
var cargo: Gadget
var offset := Vector3.ZERO

func setup(label: String) -> void:
	var model := Coat.model(label)
	add_child(model)
	Coat.dress(model, label)
	turret = model.find_child("Turret", true, false)
	upper = model.find_child("Upper", true, false)
	fore = model.find_child("Fore", true, false)
	head = model.find_child("Head", true, false)

func reach(to: Vector3, time: float) -> Tween:
	var tween := create_tween()
	tween.tween_method(jump, goal, to, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return tween

func jump(to: Vector3) -> void:
	goal = to
	var from := to - global_position
	turret.rotation.y = atan2(-from.z, from.x)
	var out := Vector2(from.x, from.z).length() - cos(DROOP) * HEAD
	var tall := from.y - sin(DROOP) * HEAD - (turret.position.y + upper.position.y)
	var far := clampf(Vector2(out, tall).length(), absf(UPPER - FORE) + 0.05, UPPER + FORE - 0.02)
	var lift := atan2(tall, out) + acos(clampf((far * far + UPPER * UPPER - FORE * FORE) / (2.0 * far * UPPER), -1, 1))
	var bend := acos(clampf((UPPER * UPPER + FORE * FORE - far * far) / (2.0 * UPPER * FORE), -1, 1)) - PI
	upper.rotation.z = lift
	fore.rotation.z = bend
	head.rotation.z = DROOP - lift - bend
	carry()

func tip() -> Vector3: return head.global_transform * Vector3(HEAD, 0, 0)

## The gripper holds a module by its middle, from above; nothing jumps, whatever way it was turned.
func hold(one: Gadget) -> void:
	cargo = one
	offset = one.global_transform * one.middle() - tip()

func carry() -> void:
	if cargo != null: cargo.global_position = tip() + offset - cargo.global_basis * cargo.middle()

## Turns what it holds on the way, and never changes its size.
func twist(to: Quaternion, time: float) -> void:
	var from := cargo.global_basis.get_rotation_quaternion()
	var size := cargo.global_basis.get_scale()
	var one := cargo
	create_tween().tween_method(func(t: float):
		if cargo != one: return
		one.global_basis = Basis(from.slerp(to, t)).scaled_local(size)
		carry(), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func let_go(under: Node3D) -> void:
	if cargo.get_parent() != under: cargo.reparent(under, true)
	cargo = null
