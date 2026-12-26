class_name Toys
extends Node3D
## All the small things around one board: who is under the mouse, and when the duck comes by.

signal poked(toy: Toy)
var list: Array[Toy] = []
var under: Toy
var camera: Camera3D
var duck: Toy
var next_duck := randf_range(14.0, 34.0)

func setup(terrain: BoardTerrain, fx: Fx, lens: Camera3D, say: Callable) -> void:
	camera = lens
	for kind in Toy.KINDS:
		if kind != "duck" and not terrain.nooks.has(kind): continue
		var toy := Toy.new()
		add_child(toy)
		toy.setup(kind)
		toy.fx = fx
		toy.ground = terrain.height_at
		toy.roof = terrain.roof
		toy.say = say.bind(toy)
		list.append(toy)
		if kind == "duck":
			duck = toy
			continue
		var at: Vector2 = terrain.nooks[kind]
		toy.position = Vector3(at.x, terrain.height_at(at.x, at.y) - (0.12 if kind == "anchor" else 0.0), at.y)
		toy.home = toy.position
		toy.rotation.y = randf_range(-0.3, 0.3)
	# Never through the chain of the anchor.
	if duck != null and terrain.nooks.has("anchor"): duck.find_way(-signf(terrain.nooks.anchor.x), terrain.is_board)

func _process(delta: float) -> void:
	if duck == null or duck.visible: return
	next_duck -= delta
	if next_duck > 0.0: return
	next_duck = randf_range(35.0, 75.0)
	send_duck()

func send_duck() -> void:
	if duck.course != null: duck.set_off()

func _exit_tree() -> void: point(Vector2(-999, -999))

## The nearest one the mouse touches.
func at(mouse: Vector2) -> Toy:
	var found: Toy = null
	var best := 1.0
	for toy in list:
		if not toy.visible: continue
		var spot := toy.global_position + toy.middle
		var place := camera.unproject_position(spot)
		var room := maxf(26.0, place.distance_to(camera.unproject_position(spot + camera.global_basis.x * toy.reach)))
		var far := place.distance_to(mouse) / room
		if far < best:
			best = far
			found = toy
	return found

func point(mouse: Vector2) -> void:
	var now := at(mouse) if is_inside_tree() and mouse.x >= 0.0 else null
	if now == under: return
	if is_instance_valid(under): under.hovered = false
	under = now
	if under != null:
		under.hovered = true
		Sfx.play("hover", 0.0, -14.0)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if under != null else Input.CURSOR_ARROW)

func poke(mouse: Vector2) -> bool:
	var toy := at(mouse)
	if toy == null: return false
	toy.poke()
	poked.emit(toy)
	return true
