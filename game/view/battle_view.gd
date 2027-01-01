class_name BattleView
extends Node3D
## Connects the rules to the scene: input, previews and playback of events.

signal finished(battle: Battle)
signal acted(events: Array[Dictionary])         # the same, with what the rules said about it; comes first
var rolling := false          # what has happened is still being shown
signal changed                 # somebody did something and the rules know already; the picture may still be catching up
signal settled(events: Array[Dictionary])      # an action was played and nobody has won

const NOWHERE := Battle.NOWHERE

var battle: Battle
var stage: Stage
var terrain := BoardTerrain.new()
var fx := Fx.new()
var hud: BattleHud
var views := {}              # unit id -> BorgActor or Charger
var gadgets := {}            # number -> Gadget
var shown := {}              # unit id -> what the picture shows right now; the rules are ahead during playback
var selected: Borg
var armed := ""              # "", "base", "claw" or "bang": which attack a click will use
var aim := {}                # the crab has its victim and now picks the way
var hover := NOWHERE
var mouse_at := Vector2.ZERO # the same in metres
var plan := {}               # what a click would do
var preview: Battle
var marked_out := false
var target_cue_at := 0
var facts := {}              # digest of the preview, see digest()
var reach: Array = []        # whom somebody could hit from where the mouse points
var routes := {}
var history: Array[Battle] = []
var busy := false
var over := false
var paused := false
var drag_orbit := false
var held_at := Vector2(-1, -1)      # where the right button went down
var panning := false
var pace := 1.0              # length of the choreography; tests hurry
var tempo := 0.85            # speed of everything that moves during playback
var auto := false            # no hit stops, no slow motion, no real mouse
var voice := true
var lan_joke_shown := false   # at most one network-specific Langouste line per match
const RARE_CHANCE := 0.12
const RARE_INTERVAL_MS := 45000
var rare_shown := {}
var rare_next_at := 0
var comics := true           # drawings and speech bubbles over the board
# Friends on other computers hear the same jokes, each in their own language: nothing is sent, all draw from the same board.
var origin := 0              # of the reef; the same for everybody at the table
var moment := 0              # fingerprint of the board after the action being shown
var beat := -1               # which event of it
var spoken := false          # somebody in the crew talks during this action
var fans_round := 2          # when the crowd may shout again over the network
var brains := []             # for each team -1 for a person, or the level of the computer, see Brain
var thinking := false
var link: Link               # friends on other computers, or null
var owners := []             # whose computer each team belongs to, 0 is the host
var missing := {}            # team -> when the computer takes over for whoever was cut off, 0 when nobody hurries
signal impatient(team: int)   # the host does not want to wait for a friend any longer
signal broken                # the computers no longer agree on what is on the board
var intent := {}             # the attack the computer is about to make; shown for a moment
var task := -1
var boiled := 0.0
var luck := RandomNumberGenerator.new()
var actor_id := -1           # who acts right now, so that the light can follow
var rings := {}
var base: MeshInstance3D     # what the rings under whoever acts lie on
var halo: MeshInstance3D     # bright rim under whoever acts
var outer: MeshInstance3D    # and a thin one around it in the colour of the crew
var echo: MeshInstance3D     # and the wave running out of it
var shade: MeshInstance3D    # shadow of the coming crate
var glows := {}              # number -> hoop under a module on the floor
var fist := 0                # which blow of the boxer the next injury belongs to
var toys := Toys.new()
var crowd := Crowd.new()
var echoing := false         # doing what a friend did, not our own
var drill := -1              # which exercise this is, see Drills; -1 for a real match
var guide: DrillGuide         # and who that is
var guided := false          # the teacher holds the claws
var settling := false
var drift := 0               # how often the picture ended up different from the rules; tests want zero

func setup(state: Battle, scenery_seed: int, minds := [], friends: Link = null, whose := []) -> void:
	battle = state
	brains = minds
	link = friends
	owners = whose
	luck.randomize()
	origin = scenery_seed
	stage = Stage.new()
	add_child(stage)
	stage.mood(battle.biome)
	add_child(terrain)
	# An exercise is nothing to look at.
	terrain.stands = drill < 0 and Picture.now.fans > 0
	terrain.build(battle, scenery_seed)
	add_child(fx)
	add_child(crowd)
	crowd.setup(terrain, battle, func(who: Node3D, joy: bool): if comics and not over and (link != null or hud.speeches.is_empty()): hud.speech(who, pick(Words.CROWD["joy" if joy else "woe"], "crowd"), 0.75))
	crowd.free = fans_free
	crowd.chance = chance
	add_child(toys)
	toys.setup(terrain, fx, stage.camera, func(line: String, toy: Toy): if comics and not over: hud.speech(toy, line, toy.high))
	# Two rings with a dark one under them: whoever plays has to stand out on light sand too.
	base = ring(Ui.INK, 0.87, 0.30)
	base.material_override.render_priority = 1
	halo = ring(Color.WHITE, 0.80, 0.085)
	outer = ring(Color.WHITE, 0.95, 0.055)
	echo = ring(Color.WHITE, 0.72, 0.075)
	for one in [base, halo, outer, echo]: add_child(one)
	# A match that goes on after a break has its dead too.
	for unit in battle.units: if unit.alive: add_view(unit)
	sync()
	hud = BattleHud.new()
	hud.view = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	stage.look_from(stage.home_focus + Vector3(0, 0.6, 0), 12.0, 24.0, -38.0, true)
	go_home()
	tint_side()
	refresh()
	if drill < 0: hud.banner(turn_words(battle.side), Ui.SIDES[battle.side], 1.6)
	fx.rehearse()
	busy = away()
	if away(): get_tree().create_timer(1.6 * pace).timeout.connect(hand_over)
	elif battle.team(battle.side).is_empty(): end_turn.call_deferred()

## The same place once more from the start, without building the sea again.
func replay(state: Battle) -> void:
	for id in views:
		if node_of(id) != null: node_of(id).queue_free()
	for one in rings.values(): one.queue_free()
	for one in gadgets.values(): if is_instance_valid(one): one.queue_free()
	views = {}
	rings = {}
	gadgets = {}
	history.clear()
	battle = state
	terrain.battle = state
	selected = null
	actor_id = -1
	armed = ""
	aim = {}
	for unit in battle.units: add_view(unit)
	sync()
	hud.pops.clear()
	refresh()

func _exit_tree() -> void:
	if task >= 0: WorkerThreadPool.wait_for_task_completion(task)

func go_home() -> void:
	var window := get_viewport().get_visible_rect().size
	var narrow := clampf((1.78 - window.x / window.y) / 0.5, 0.0, 1.0)
	# Bigger letters make the columns at the sides wider, so the board steps back between them.
	stage.wide = (27.5 + narrow * 6.0) * (1.13 if BattleHud.large else 1.0)
	stage.look_from(stage.home_focus, stage.wide, 54.0, 0.0)

func tint_side() -> void:
	terrain.material.set_shader_parameter("side_light", light_of(battle.side))

static func light_of(who: int) -> Vector3: return [Vector3(1.0, 0.55, 0.03), Vector3(0.07, 0.42, 1.0), Vector3(0.62, 0.20, 1.0), Vector3(0.10, 0.85, 0.32)][Ui.tones[who]]

func ground(cell: Vector2i) -> Vector3:
	var at := Hex.to_world(cell)
	return Vector3(at.x, terrain.stand_height(at.x, at.y), at.y)

func add_view(unit: Borg) -> void:
	var node: Node3D
	if unit.is_charger():
		node = Charger.new()
		add_child(node)
		node.setup(Ui.tones[unit.team], Ui.flags[unit.team])
	else:
		node = BorgActor.new()
		node.ground = terrain.stand_height
		if unit.huge(): node.bulk = 1.35
		add_child(node)
		node.setup(unit.look(), Ui.tones[unit.team], Ui.flags[unit.team], unit.team % 2 == 1, unit.skin)
	node.unit_id = unit.id
	node.position = ground(unit.pos)
	if node is BorgActor:
		node.face(unit.dir, true)
		node.plant_all()
		var base := ring(Ui.SIDES[unit.team], 0.90 if unit.huge() else 0.72, 0.075)
		add_child(base)
		rings[unit.id] = base
	views[unit.id] = node

func ring(color: Color, radius: float, width: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = BoardLines.hoop(radius, width)
	node.material_override = BoardLines.paint(color, 0.95)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func node_of(id: int) -> Node3D:
	var node = views.get(id)
	return node if node != null and is_instance_valid(node) else null

func gadget(number: int) -> Gadget:
	if not gadgets.has(number) or not is_instance_valid(gadgets[number]):
		var one := Gadget.new()
		add_child(one)
		gadgets[number] = one.setup(battle.kind_of(number), number)
	return gadgets[number]

# --- the picture always follows the rules --------------------------------------------

## Compares what is on screen with the rules; "" when they agree.
func difference() -> String:
	for unit in battle.units:
		var node := node_of(unit.id)
		if unit.alive != (node != null and views.has(unit.id)): return "%s %d alive %s" % [unit.kind, unit.id, unit.alive]
		if not unit.alive: continue
		if node.position.distance_to(ground(unit.pos)) > 0.25: return "%s %d stands elsewhere" % [unit.kind, unit.id]
		if shown[unit.id].hp != unit.hp: return "%s %d shows %d lives, has %d" % [unit.kind, unit.id, shown[unit.id].hp, unit.hp]
		if node is BorgActor:
			if (node.soap != null) != unit.bubbled: return "%s %d bubble %s" % [unit.kind, unit.id, unit.bubbled]
			if node.bracing != unit.braced: return "%s %d braced %s" % [unit.kind, unit.id, unit.braced]
			for slot in ["claw", "back"]:
				var worn: Gadget = node.gadgets.get(slot)
				if (worn.number if worn != null else 0) != unit.get(slot): return "%s %d wears something else on its %s" % [unit.kind, unit.id, slot]
	for cell in battle.loose:
		var one: Gadget = gadgets.get(battle.loose[cell])
		if one == null or not one.resting or Vector2(one.position.x, one.position.z).distance_to(Hex.to_world(cell)) > 0.4: return "module %d lies elsewhere" % battle.loose[cell]
	return ""

## Puts everything where the rules say. After a playback it should change nothing.
func sync() -> void:
	var homes := {}
	shown = {}
	for unit in battle.units:
		shown[unit.id] = {"hp": unit.hp, "claw": unit.claw, "back": unit.back, "braced": unit.braced, "alive": unit.alive, "stuck": unit.stuck}
		var node := node_of(unit.id)
		if not unit.alive or node == null: continue
		node.position = ground(unit.pos)
		if node is Charger:
			node.show_life(unit.hp)
			continue
		node.bracing = unit.braced
		node.enclose(unit.bubbled)
		for slot in ["claw", "back"]:
			var number: int = unit.get(slot)
			if number == 0: continue
			homes[number] = true
			if node.gadgets.get(slot) != gadget(number):
				release(gadget(number))
				node.wear(slot, gadget(number))
			if slot == "back": gadget(number).running = float(gadget(number).kind == "propeller" and not unit.acted and unit.used.size() >= unit.strikes)
	for cell in battle.loose:
		homes[battle.loose[cell]] = true
		lay_down(gadget(battle.loose[cell]), cell)
	for number in gadgets.keys():
		if homes.has(number): continue
		if is_instance_valid(gadgets[number]):
			release(gadgets[number])
			gadgets[number].queue_free()
		gadgets.erase(number)
	mark_loose()
	cast_shade()

## Nobody wears it any more.
func release(one: Gadget) -> void:
	for id in views:
		var node := node_of(id)
		if node is BorgActor:
			for slot in node.gadgets.keys():
				if node.gadgets[slot] == one: node.gadgets.erase(slot)
	if one.get_parent() != self: one.reparent(self, true)

func lay_down(one: Gadget, cell: Vector2i) -> void:
	release(one)
	one.rest()
	one.rotation = Vector3(0, 0.5 + one.number * 0.7 if not one.is_claw() else -0.35, 0)
	one.position = ground(cell)

func mark_loose() -> void:
	for number in glows: glows[number].queue_free()
	glows = {}
	for cell in battle.loose:
		var hoop := ring(Color("ff8ad0") if battle.is_supply(battle.loose[cell]) else Color("fff0c0"), 0.62, 0.045)
		hoop.position = ground(cell) + Vector3(0, 0.05, 0)
		add_child(hoop)
		glows[battle.loose[cell]] = hoop

func cast_shade() -> void:
	if shade != null: shade.queue_free()
	shade = null
	if battle.crate.is_empty(): return
	shade = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 1.7)
	quad.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.0, 0.02, 0.03, 0.85)
	m.albedo_texture = Fx.soft()
	quad.material = m
	shade.mesh = quad
	shade.position = ground(battle.crate.at) + Vector3(0, 0.07, 0)
	add_child(shade)
	var hoop := ring(Color("ffd890"), 0.74, 0.05)
	shade.add_child(hoop)

# --- selection and previews ------------------------------------------------------------

func select(unit: Borg) -> void:
	if busy or over or unit == null or not unit.alive or unit.team != battle.side or unit.is_charger(): return
	if selected != unit:
		Sfx.play("select", 0.04, -6.0)
		Pad.feel("select")
		greet(unit)
	selected = unit
	armed = ""
	aim = {}
	refresh()

## A little hop: "it is my turn".
func greet(unit: Borg) -> void:
	var node := node_of(unit.id)
	if node is BorgActor and not busy and not node.airborne: node.toss(node.position, 0.24, 0.2, 0.0)

func arm(weapon: String) -> void:
	if busy or over or selected == null: return
	aim = {}
	if armed == weapon: armed = ""
	elif battle.can_attack(selected, weapon):
		armed = weapon
		if battle.targets(selected, weapon).is_empty():
			Sfx.play("deny", 0.0, -8.0)
			hud.popup(ground(selected.pos) + Vector3(0, 1.1, 0), Words.BATTLE.nobody, Ui.PAPER, 32)
	else: Sfx.play("deny", 0.0, -6.0)
	refresh()

func cancel() -> bool:
	if aim.is_empty() and armed == "": return false
	if not aim.is_empty(): aim = {}
	else: armed = ""
	refresh()
	return true

## The attack a click on a cell would use. Friends are hit only on purpose, with the button pressed first.
func weapon_for(cell: Vector2i, state := battle, unit := selected) -> String:
	var other := state.at(cell)
	if unit == null: return ""
	if other == null:
		# A rock is only for whoever asks for it, so that a click on it does not fire the plunger by mistake.
		if state.ground(cell) == "rock": return "claw" if armed == "claw" and cell in state.targets(unit, "claw") else ""
		# The magnet also takes what nobody wears; a click on something within reach still means walking there.
		if armed in ["base", "bang"] or state != battle or not battle.loose.has(cell) or (armed == "" and routes.has(cell)): return ""
		return "claw" if cell in battle.targets(unit, "claw") else ""
	for weapon in ([armed] if armed != "" else ["claw", "base"]):
		if cell in state.targets(unit, weapon) and (other.team != unit.team or armed != ""): return weapon
	return ""

func targets_now(state := battle, unit := selected) -> Array:
	if unit == null: return []
	var result := []
	for weapon in ([armed] if armed != "" else ["claw", "base"]):
		for cell in state.targets(unit, weapon):
			if cell not in result and weapon_for(cell, state, unit) != "": result.append(cell)
	return result

## The victim goes to that side of itself where the mouse is.
func turn_towards(cell: Vector2i, weapon: String) -> int:
	if battle.sides(selected, weapon, cell).size() < 2: return 0
	var from := mouse_at - Hex.to_world(cell)
	var side_of := func(turn: int) -> float: return from.dot(Hex.to_world(Hex.DIRS[battle.shove_dir(selected, cell, turn, weapon)]))
	return 1 if side_of.call(1) > side_of.call(0) else 0

func plan_at(cell: Vector2i) -> Dictionary:
	if busy or over or selected == null: return {}
	if not aim.is_empty():
		return {"t": "attack", "id": selected.id, "weapon": aim.weapon, "at": aim.at, "turn": turn_towards(aim.at, aim.weapon)}
	if not battle.cells.has(cell): return {}
	# A round blow may also be set off by clicking on whoever deals it.
	if armed == "bang" and cell == selected.pos and battle.attack_of(selected, "bang") in Defs.ROUND:
		var around := battle.targets(selected, "bang")
		if not around.is_empty(): cell = around[0]
	var weapon := weapon_for(cell)
	if weapon != "": return {"t": "attack", "id": selected.id, "weapon": weapon, "at": cell, "turn": turn_towards(cell, weapon)}
	if routes.has(cell): return {"t": "move", "id": selected.id, "to": cell}
	return {}

func refresh() -> void:
	routes = {}
	if selected != null: selected = battle.by_id(selected.id)
	if selected == null or not selected.alive or selected.team != battle.side:
		var team := battle.team(battle.side)
		selected = team[0] if not team.is_empty() else null
	if selected != null and not busy and not over: routes = battle.reachable(selected)
	look_at_cell(hover)

func look_at_cell(cell: Vector2i) -> void:
	hover = cell
	plan = plan_at(cell)
	preview = null
	facts = {}
	reach = []
	if not plan.is_empty():
		var trial := battle.clone()
		if carry_out(trial, plan):
			preview = trial
			facts = digest(trial.take_log())
			if plan.t == "move": reach = targets_now(trial, trial.by_id(selected.id))
	var lethal: bool = facts.get("gone", {}).keys().any(func(id): return battle.by_id(id).team != battle.side)
	if lethal and not marked_out and not auto and not away() and Time.get_ticks_msec() >= target_cue_at:
		Sfx.play("target", 0.0, -12.0)
		target_cue_at = Time.get_ticks_msec() + 1200
	marked_out = lethal
	paint()

## What the end of the turn would bring; shown while the mouse is on its button.
func look_at_end() -> void:
	if busy or over: return
	var trial := battle.clone()
	trial.end_turn()
	preview = trial
	facts = digest(trial.take_log())
	facts.end_turn = true

## The same call for a preview and for the real thing.
static func carry_out(state: Battle, command: Dictionary) -> bool:
	if command.t == "end":
		if state.winner >= 0: return false
		state.end_turn()
		return true
	var unit := state.by_id(command.id)
	match command.t:
		"move": return state.do_move(unit, command.to)
		"swap": return state.do_swap(unit)
		"attack": return state.do_attack(unit, command.weapon, command.at, command.turn)
	return false

## Everything worth drawing from a list of events.
static func digest(events: Array[Dictionary]) -> Dictionary:
	var result := {"loss": {}, "slides": [], "tears": [], "gone": {}, "held": [], "snaps": [], "drops": [], "brace": [], "pulls": [], "bubble": [], "stuck": [], "again": [], "trades": []}
	for event in events:
		match event.type:
			"hurt": result.loss[event.id] = result.loss.get(event.id, 0) + event.amount
			"slide": result.slides.append({"id": event.id, "from": event.path[0], "to": event.path[-1]})
			"tear": result.tears.append(event)
			"held": result.held.append(event.id)
			"walk": if event.how in ["plow", "hop", "plunge", "burrow", "dive"]: result.slides.append({"id": event.id, "from": event.path[0], "to": event.path[-1]})
			"trade": result.trades.append(event)
			"bubble", "stuck", "again": result[event.type].append(event.id)
			"burst": result.tears.append({"id": event.id, "module": event.module, "from": event.at, "to": NOWHERE, "lost": true, "slot": "back"})
			"attract":
				if event.worn:
					result.pulls.append(event)
					result.snaps.append({"id": event.id, "module": event.module, "at": event.to})
				else: result.tears.append(event)
			"snap", "use": result.snaps.append(event)
			"brace": result.brace.append_array(event.ids)
			"fall": result.gone[event.id] = "fall"
			"out":
				result.gone[event.id] = "out"
				for one in event.dropped: result.tears.append({"id": event.id, "module": one.module, "from": event.at, "to": one.to, "lost": one.lost, "slot": one.slot})
			"current":
				for move in event.moves:
					if move.has("id"): result.slides.append({"id": move.id, "from": move.from, "to": move.to})
					else: result.drops.append(move)
	return result

func paint() -> void:
	terrain.clear_overlay()
	if not busy and not over and selected != null:
		terrain.mark(routes.keys(), 0)
		terrain.mark(targets_now(), 1)
		if not plan.is_empty(): terrain.mark([hover], 1, true)
	terrain.push_overlay()
	if busy or over or selected == null: return
	var lines := terrain.lines
	lines.outline("move", routes.keys(), 0.10, 0.07, Ui.SIDES[battle.side])
	# Where a friend with a bass box makes the next blow harder.
	lines.outline("bass", louder(), 0.22, 0.10, LOUD)
	lines.outline("aim", targets_now(), 0.08, 0.10, Ui.RED)
	lines.outline("reach", reach, 0.12, 0.06, Color("ff9a80"), 0.9)
	lines.way(([selected.pos] + routes[plan.to].filter(func(c): return c != selected.pos)) if plan.get("t") == "move" else [])
	# The cursor of the gamepad is always there, only brighter where it would do something.
	var under: Array = [aim.at if not aim.is_empty() else hover] if not plan.is_empty() or Pad.on else []
	lines.outline("rim", under, 0.145, 0.20, Ui.INK, 1.0 if not plan.is_empty() else 0.6)
	lines.layer("rim").material_override.render_priority = 3
	lines.layer("hover").material_override.render_priority = 4
	lines.outline("hover", under, 0.20, 0.09, Color(1.0, 0.98, 0.92), 1.0 if not plan.is_empty() else 0.6)

# --- what the others could do next ---------------------------------------------------

const PATIENCE := 0.25               # passing over somebody with the mouse draws nothing yet
var watched: Array = []              # ids of the rivals whose reach is drawn
var asking: Array = []
var asked_for := 0.0
var spying := false                  # the button of the gamepad is held

## Whose reach the player wants to see: of all with the key held, otherwise of whoever is under the cursor, on the board or on a card.
func suspects() -> Array:
	if busy or over or paused or auto or guided or drill >= 0 or selected == null or not aim.is_empty() or away(): return []
	var rivals := battle.foes(battle.side)
	if spying or (not Chat.writing and Pad.keyboard_allowed(self) and Input.is_physical_key_pressed(KEY_V)): return rivals.map(func(u): return u.id)
	if armed != "": return []
	var one: Borg = hud.on_card()
	if one == null and plan.is_empty(): one = battle.at(hover)
	return [one.id] if one in rivals else []

func scout(delta: float) -> void:
	var now := suspects()
	asked_for = asked_for + delta if now == asking else 0.0
	asking = now
	if now == watched or (now.size() == 1 and asked_for < PATIENCE and watched.is_empty() and not Pad.on): return
	watched = now
	draw_threat()

func draw_threat() -> void:
	var hit := {}
	for id in watched:
		var unit := battle.by_id(id)
		if unit == null: continue
		var one := battle.threat(unit)
		hit.merge(one.walk)
		hit.merge(one.hit)
		hit[unit.pos] = true
	# Nobody stands in the abyss, so it does not count. A rock or a pit in the middle needs no outline of its own.
	for cell in hit.keys(): if battle.ground(cell) == "abyss": hit.erase(cell)
	for cell in battle.cells:
		if battle.ground(cell) in ["rock", "abyss"] and range(6).filter(func(d): return hit.has(Hex.neighbor(cell, d)) and battle.ground(Hex.neighbor(cell, d)) not in ["rock", "abyss"]).size() >= 4: hit[cell] = true
	terrain.lines.outline("threat", hit.keys(), 0.03, 0.15, THREAT)
	terrain.lines.layer("threat").material_override.render_priority = 5

var cheered := 0      # until when the bass box plays
const THREAT := Color("b03cff")
const LOUD := Color(1.0, 0.16, 0.62)

func louder() -> Array:
	if selected == null or busy or over or selected.used.size() >= selected.strikes: return []
	var boxes := battle.units.filter(func(u): return u.alive and u != selected and u.team == selected.team and battle.wears(u, "speaker"))
	if boxes.is_empty(): return []
	return routes.keys().filter(func(cell): return boxes.any(func(u): return Hex.distance(u.pos, cell) == 1))

func click(cell: Vector2i) -> void:
	if busy or over or selected == null: return
	look_at_cell(cell)
	if not aim.is_empty():
		# Anywhere around the victim confirms what the arrow shows; farther away means "never mind".
		if mouse_at.distance_to(Hex.to_world(aim.at)) < 2.7: issue(plan)
		else: cancel()
		return
	if plan.is_empty():
		var other := battle.at(cell) if battle.cells.has(cell) else null
		if other == null: cancel()
		elif other == selected and battle.swappable(selected) != 0: swap()
		elif other.team == battle.side and not other.is_charger(): select(other)
		elif other.team != battle.side:
			Sfx.play("deny", 0.0, -6.0)
			hud.popup(ground(cell) + Vector3(0, 1.1, 0), Words.BATTLE[battle.refusal(selected, [armed] if armed != "" else ["claw", "base"], cell)], Ui.PAPER, 32)
		return
	if plan.t == "attack" and battle.sides(selected, plan.weapon, plan.at).size() > 1:
		aim = {"weapon": plan.weapon, "at": plan.at}
		Sfx.play("select", 0.0, -5.0, 1.2)
		look_at_cell(cell)
		return
	issue(plan)

func swap() -> void:
	if selected != null and battle.swappable(selected) != 0: issue({"t": "swap", "id": selected.id})

## Everything a player does goes through here as plain data.
func issue(command: Dictionary) -> bool:
	if busy or over or (drill >= 0 and command.t == "end"): return false
	hud.sure = 0.0
	settling = false
	if not echoing and not brained(): stir()
	if command.t == "undo":
		if history.is_empty(): return false
		step_back()
		report(command)
		if not echoing: changed.emit()
		return true
	var before := battle.clone()
	if not carry_out(battle, command): return false
	report(command)
	acted.emit(battle.log)
	if not echoing: changed.emit()      # what came from elsewhere is checked first, see listen()
	if command.has("id"): selected = battle.by_id(command.id)
	if command.t in ["move", "swap"]: history.append(before)
	else: history.clear()
	if command.t == "end":
		armed = ""
		Sfx.play("turn", 0.0, -3.0)
	if command.t == "attack": armed = ""
	aim = {}
	run_log()
	return true

## Is the computer on turn?
func brained() -> bool: return battle.side < brains.size() and brains[battle.side] >= 0

## Is the one on turn sitting at another computer?
func remote() -> bool: return link != null and owners[battle.side] != link.me

## Nobody here may click now.
func away() -> bool: return brained() or remote() or guided

# --- the time for a turn over the network -------------------------------------------------------

const DOZE := 20.0           # s for somebody who did nothing at all in their last turn
const NEAR := 30.0           # the clock shows itself only now; before that nobody has to hurry
const TICKS := 10.0          # and from here it can be heard
var limit := 0.0             # s for a turn, 0 for as long as anybody likes
var left := -1.0             # of them, below zero when nobody knows
var clocked := -1            # which turn that is about
var clock_heard_at := 0      # host: when somebody last told the time
var heard_clock := {}        # what the one who plays said last
var awake := false           # somebody here has touched something this turn
var dozing := false
var next_word := 0

func turn_number() -> int: return battle.round_no * 4 + battle.side

## Only the computer of whoever plays counts and ends the turn; the others are told how it goes. Animations are not counted.
func count_down(delta: float) -> void:
	if limit <= 0.0 or link == null or over: return
	if clocked != turn_number():
		clocked = turn_number()
		awake = false
		left = -1.0
		next_word = 0
		if not away(): left = minf(limit, DOZE) if dozing else limit
	if away():
		if heard_clock.get("turn", -1) == clocked:
			left = heard_clock.left
			heard_clock = {}
		elif left > 0.0 and not busy: left = maxf(0.0, left - delta)
		return
	# The friend this computer stood in for, or a seat that has just been given back.
	if left < 0.0: left = limit
	if busy: return
	var before := left
	left = maxf(0.0, left - delta)
	if left < TICKS and ceilf(before) != ceilf(left): Sfx.play("hover", 0.0, -4.0)
	if Time.get_ticks_msec() >= next_word:
		next_word = Time.get_ticks_msec() + 3000
		link.tell({"t": "clock", "turn": clocked, "left": ceili(left)})
	if left > 0.0: return
	var slept := not awake
	end_turn()
	dozing = slept
	hud.say(Words.NET.time_out)

## Somebody is here after all: they get all their time.
func stir() -> void:
	awake = true
	if not dozing or link == null or away(): return
	dozing = false
	left = limit
	next_word = 0

func clock_shown() -> bool: return limit > 0.0 and link != null and not over and left >= 0.0 and left <= NEAR and not brained() and not missing.has(battle.side)

static func clock_words(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]

func turn_words(who: int) -> String:
	if link != null and owners[who] == link.me and brains[who] < 0: return Words.NET.yours
	return Words.BATTLE.turn % Words.SIDES[Ui.flags[who]]

func hand_over() -> void:
	if over: return
	if remote(): listen()
	elif brained(): ponder()

## What was done here has to happen at the friends' too. The sum tells them whether they ended up with the same board.
func report(command: Dictionary) -> void:
	if link != null and not echoing: link.tell({"t": "do", "command": command, "sum": battle.checksum()})

## The board with everything the friends have done, even what is not shown here yet; before it what may still be taken back.
func latest() -> Array:
	var past := history.map(func(b): return b.clone())
	var now := battle.clone()
	for one in link.inbox if link != null else []:
		if (one.from >= 0 and one.from != owners[now.side]) or not Link.fair_command(one.command, now): break
		if one.command.t == "undo":
			if past.is_empty(): break
			now = past.pop_back()
			continue
		var before := now.clone()
		if not carry_out(now, one.command): break
		if one.command.t in ["move", "swap"]: past.append(before)
		else: past.clear()
	return past + [now]

## Waits for what a friend does and does the same here.
func listen() -> void:
	busy = true
	while link != null and remote() and (link.inbox.is_empty() or paused): await get_tree().process_frame
	if link == null or over: return
	if not remote():
		# The friend has left and somebody else plays for them now.
		busy = away()
		refresh()
		hand_over()
		return
	var one: Dictionary = link.inbox.front()      # it stays there until it is done, see latest()
	var command: Dictionary = one.command
	if (one.from >= 0 and one.from != owners[battle.side]) or not Link.fair_command(command, battle):
		broken.emit()
		return
	if command.has("id"):
		selected = battle.by_id(command.id)
		actor_id = command.id
	if command.t == "attack":
		intent = command
		await wait(0.6)
		while paused: await get_tree().process_frame
		intent = {}
		if link == null or over: return
	link.inbox.pop_front()
	busy = false
	echoing = true
	var done_it := issue(command)
	echoing = false
	if not done_it or battle.checksum() != one.sum:
		over = true
		busy = true
		broken.emit()
		return
	changed.emit()
	if command.t == "undo":
		busy = true
		listen()

## The computer thinks in a thread; the sea goes on moving meanwhile. Then it does one thing like anybody else.
func ponder() -> void:
	if over: return
	busy = true
	thinking = true
	var state := battle.clone()
	state.rng.seed = luck.randi()      # what falls from above next is a secret for it too
	var level: int = brains[battle.side]
	var found := {}
	var from := Time.get_ticks_msec()
	task = WorkerThreadPool.add_task(func(): found.command = Brain.decide(state, luck, level))
	while not WorkerThreadPool.is_task_completed(task): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	await wait(maxf(0.02, 0.30 - (Time.get_ticks_msec() - from) * 0.001))
	while paused: await get_tree().process_frame
	var command: Dictionary = found.command
	if command.has("id"):
		selected = battle.by_id(command.id)
		actor_id = command.id
	if command.t == "attack":
		intent = command
		await wait(0.6)
		while paused: await get_tree().process_frame
		intent = {}
	thinking = false
	if not brained() or remote():
		# Whoever the computer stood in for is back.
		busy = away()
		refresh()
		if away(): hand_over()
		return
	busy = false
	if not issue(command): issue({"t": "end"})

func undo() -> void: issue({"t": "undo"})
func end_turn() -> void: issue({"t": "end"})

## Can this one still do something useful? Whoever only stands there with nobody in reach cannot.
func ready_for_more(unit: Borg) -> bool:
	var left := unit.budget()
	return left.x > 0 or (left.y > 0 and ["base", "claw", "bang"].any(func(weapon): return not battle.targets(unit, weapon).is_empty()))

## Whoever still can, those who can strike apart from those who can only walk: [Borg], [Borg].
func still_able() -> Array:
	var team := battle.team(battle.side)
	# A friend in reach is no reason to strike.
	var rival := func(cell: Vector2i) -> bool: return battle.at(cell) != null and battle.at(cell).team != battle.side
	var strikes := func(unit: Borg) -> bool: return unit.budget().y > 0 and ["base", "claw", "bang"].any(func(weapon): return battle.targets(unit, weapon).any(rival))
	return [team.filter(strikes), team.filter(func(u): return u.budget().x > 0 and not strikes.call(u))]

## From the keyboard: with somebody still able to act the first press only asks. A turn cannot be taken back.
func close_turn() -> void:
	if busy or over or drill >= 0: return
	if hud.sure <= 0.0 and battle.team(battle.side).any(ready_for_more):
		hud.sure = BattleHud.SURE
		Sfx.play("select", 0.0, -8.0)
		return
	hud.sure = 0.0
	end_turn()

func step_back() -> void:
	battle = history.pop_back()
	terrain.battle = battle
	armed = ""
	aim = {}
	Sfx.play("undo", 0.0, -4.0)
	var before := {}
	for id in views:
		if node_of(id) != null: before[id] = node_of(id).position
	sync()
	for id in before:
		var node := node_of(id)
		if node is BorgActor and node.position.distance_to(before[id]) > 0.05:
			node.face(battle.by_id(id).dir)
			node.plant_all()
			fx.bubbles(node.position + Vector3(0, 0.3, 0), 8, 0.7)
	refresh()

func _process(_delta: float) -> void:
	steer(_delta)
	scout(_delta)
	var id := actor_id if busy else (selected.id if selected != null else -1)
	var node := node_of(id)
	var on: bool = node is BorgActor and not over and not node.dead
	var tone := light_of(battle.by_id(id).team) if on else Vector3.ONE
	terrain.material.set_shader_parameter("active_spot", Vector4(node.position.x, node.position.z, 1.0, 0) if on else Vector4.ZERO)
	terrain.material.set_shader_parameter("active_light", tone)
	for one in [base, halo, outer]: one.visible = on
	echo.visible = on and not Stage.calm
	if on:
		var bright := Color(tone.x, tone.y, tone.z).lerp(Color(1.0, 0.95, 0.85), 0.75)
		var beat := fmod(Time.get_ticks_msec() * 0.0008, 1.0)
		for one in [base, halo, outer, echo]: one.position = Vector3(node.position.x, maxf(terrain.stand_height(node.position.x, node.position.z), -0.12) + 0.055, node.position.z)
		halo.material_override.set_shader_parameter("tint", Vector3(bright.r, bright.g, bright.b))
		for one in [outer, echo]: one.material_override.set_shader_parameter("tint", tone)
		echo.material_override.set_shader_parameter("strength", (1.0 - beat) * 0.8)
		echo.scale = Vector3.ONE * (1.34 + beat * 0.35)
	for key in rings.keys():
		var owner_node := node_of(key)
		if owner_node == null or owner_node.dead or owner_node.naked:
			rings[key].queue_free()
			rings.erase(key)
			continue
		rings[key].position = Vector3(owner_node.position.x, terrain.stand_height(owner_node.position.x, owner_node.position.z) + 0.05, owner_node.position.z)
		rings[key].visible = key != id
	for unit_id in views:
		var one := node_of(unit_id)
		if one is BorgActor:
			var unit := battle.by_id(unit_id)
			var tired := unit != null and unit.acted and unit.team == battle.side and not busy
			one.tired = move_toward(one.tired, 1.0 if tired else 0.0, _delta * 4.0)
	boiled += _delta
	if boiled > 0.12 and battle.boil < Defs.RADIUS:
		boiled = 0.0
		var hot := battle.cells.keys().filter(battle.boiling)
		if not hot.is_empty(): fx.bubbles(ground(hot.pick_random()) + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)), 7, 1.1, 0.13)
	if shade != null: shade.scale = Vector3.ONE * (1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.004))

# --- input ---------------------------------------------------------------------------

func spot_under(mouse: Vector2) -> Vector3:
	var origin := stage.camera.project_ray_origin(mouse)
	var ray := stage.camera.project_ray_normal(mouse)
	var t := (origin.y - 2.2) / -ray.y
	while t < 70.0:
		var p := origin + ray * t
		if p.y <= terrain.height_at(p.x, p.z) or p.y < 0.0: return p
		t += 0.05
	return Vector3(99, 0, 99)

func cell_under(mouse: Vector2) -> Vector2i:
	var p := spot_under(mouse)
	mouse_at = Vector2(p.x, p.z)
	var cell := Hex.from_world(mouse_at)
	return cell if battle.cells.has(cell) else NOWHERE

func _unhandled_input(event: InputEvent) -> void:
	if Chat.writing: return
	if not event is InputEventMouseMotion or (event.device != Pad.POINTER and event.relative.length() > 2.0): stir()
	if paused or over or auto or guided or event.device == Pad.POINTER or not Pad.keyboard_allowed(self): return
	if event is InputEventMouseMotion:
		if held_at.x >= 0.0 and (panning or event.position.distance_to(held_at) > 8.0):
			if not event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
				let_go()
				return
			stage.drag(event.position - event.relative if panning else held_at, event.position)
			panning = true
			return
		if drag_orbit and not event.button_mask & MOUSE_BUTTON_MASK_MIDDLE: drag_orbit = false      # let go while the game was paused
		if drag_orbit:
			stage.orbit_target = clampf(stage.orbit_target - event.relative.x * 0.25, -70, 70)
			stage.pitch_target = clampf(stage.pitch_target + event.relative.y * 0.15, 30, 74)
			return
		var turn: int = plan.get("turn", 0)
		var cell := cell_under(event.position)
		toys.point(event.position if playful(event.position) else Vector2(-1, -1))
		if cell != hover or not aim.is_empty() or facts.has("end_turn") or (plan.get("t") == "attack" and turn != turn_towards(plan.at, plan.weapon)): look_at_cell(cell)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE: drag_orbit = event.pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			# Held and moved it drags the board, a mere click takes back.
			if event.pressed: held_at = event.position
			elif held_at.x >= 0.0:
				if not panning and not busy and not cancel(): undo()
				let_go()
		elif not event.pressed: return
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if not playful(event.position) or not toys.poke(event.position): click(cell_under(event.position))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP: stage.zoom(event.position, 0.89)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: stage.zoom(event.position, 1.0 / 0.89)
	elif event is InputEventMagnifyGesture: stage.zoom(event.position, 1.0 / maxf(0.2, event.factor))
	elif event is InputEventPanGesture:
		if event.shift_pressed: stage.drag(event.position, event.position - event.delta * 14.0)
		else: stage.zoom(event.position, exp(event.delta.y * 0.016))
	elif event is InputEventKey and event.pressed and not event.echo: key(event)

## The toys around may be poked at any time, also while somebody else plays. The board always comes first.
func playful(mouse: Vector2) -> bool: return aim.is_empty() and not battle.cells.has(cell_under(mouse)) and not hud.covers(mouse)

func let_go() -> void:
	held_at = Vector2(-1, -1)
	panning = false

## W A S D and the arrows move the camera for as long as they are held.
func steer(delta: float) -> void:
	if paused or over or auto or Chat.writing or not Pad.keyboard_allowed(self): return
	var way := Vector2.ZERO
	for one in [[KEY_A, KEY_LEFT, Vector2.LEFT], [KEY_D, KEY_RIGHT, Vector2.RIGHT], [KEY_W, KEY_UP, Vector2.UP], [KEY_S, KEY_DOWN, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(one[0]) or Input.is_physical_key_pressed(one[1]): way += one[2]
	if way != Vector2.ZERO and not (Input.is_key_pressed(KEY_META) or Input.is_key_pressed(KEY_CTRL)): stage.glide(way.normalized(), delta)

func key(event: InputEventKey) -> void:
	match event.physical_keycode:
		KEY_Q: stage.orbit_target = clampf(stage.orbit_target - 30, -60, 60)
		KEY_E: stage.orbit_target = clampf(stage.orbit_target + 30, -60, 60)
		KEY_HOME, KEY_C: go_home()
		KEY_TAB: cycle()
		KEY_Z, KEY_BACKSPACE: undo()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: close_turn()
		KEY_1, KEY_KP_1: arm("base")
		KEY_2, KEY_KP_2: arm("claw")
		KEY_3, KEY_KP_3: arm("bang")

func cycle(way := 1) -> void:
	var next := beside(way)
	if not busy and next != null: select(next)

## Whoever is next in that direction and can still do something; those who are done are passed over while anybody else is left.
func beside(way: int) -> Borg:
	var team := battle.team(battle.side)
	if selected == null or team.is_empty(): return null
	var at := team.find(selected)
	for i in range(1, team.size()):
		var one: Borg = team[posmod(at + way * i, team.size())]
		if ready_for_more(one) or battle.swappable(one) != 0: return one
	return team[posmod(at + way, team.size())]

# --- playback ------------------------------------------------------------------------

var sling: BorgActor       # has its shovel under somebody

func fling() -> void:
	if sling == null or not is_instance_valid(sling): return
	var spring: Gadget = sling.gadgets.get("claw")
	Sfx.play("catapult", 0.04, 0.0, 1.0, spring.global_position if spring != null else sling.global_position)
	stage.shake(0.45)
	if spring != null and spring.coil != null: spring.release()
	sling.heave()
	sling = null

var bell := Callable()      # of the plunger, while it holds

func unstick(at: Vector3) -> void:
	if not bell.is_valid(): return
	Sfx.play("pop", 0.05, 2.0, 0.55, at)
	fx.bubbles(at, 8)
	bell.call()
	bell = Callable()

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds * pace).timeout

## Waits for a movement. One that was cut short or never had anywhere to go must not stop the match: it never says `finished`.
func done(tween: Tween) -> void:
	while tween.is_valid() and tween.is_running(): await get_tree().process_frame

## Somebody at this computer plays for them.
func local(team: int) -> bool:
	if drill >= 0: return team == Drills.PLAYER
	return (team >= brains.size() or brains[team] < 0) and (link == null or owners[team] == link.me)

## In the hand, for whoever plays with a gamepad: `what` for the one who did it, `taken` for those it was done to.
func feel(what: String, ids := [], taken := what) -> void:
	if auto or paused: return
	var struck := Pad.sources_of(ids.map(func(id): return battle.by_id(id).team))
	for source in struck: Pad.feel(taken, source)
	if what == "" or by_sea or not local(battle.side): return
	var source := Pad.vibration_source()
	if source != "" and source not in struck: Pad.feel(what, source)

## Hit stop: a few frozen frames make impacts readable and heavy.
func freeze(seconds: float) -> void:
	if auto or Stage.calm: return
	await get_tree().physics_frame      # sounds with a place start there; frozen time would hold them back
	Engine.time_scale = 0.04
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = tempo if busy else 1.0

## Slow motion that runs beside the playback; `seconds` are real.
func slow(scale_to: float, seconds: float) -> void:
	if auto or Stage.calm: return
	Engine.time_scale = scale_to
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func(): Engine.time_scale = tempo if busy else 1.0)

func run_log() -> void:
	busy = true
	rolling = true
	actor_id = selected.id if selected != null else -1
	Engine.time_scale = tempo
	preview = null
	facts = {}
	plan = {}
	terrain.fade_overlay(0.45)
	paint()
	fist = 0
	var events := battle.take_log()
	moment = battle.checksum()
	beat = -1
	var chat := chatter(events)
	spoken = not chat.is_empty()
	if not comics: chat = {}      # it still had to be drawn, the friends may be listening
	if not chat.has("rare"): speak(events, spoken)
	for index in events.size():
		var talks: bool = chat.get("index", -1) == index and node_of(chat.id) != null
		# At the start of a turn the big sign goes first.
		if talks and not chat.has("rare") and events[index].type != "turn": hud.speech(node_of(chat.id), chat.line)
		if talks and chat.get("rare", "") == "depth": show_rare(chat, node_of(chat.id))
		coming = events[index + 1] if index + 1 < events.size() else {}
		beat = index
		await play(events[index])
		if talks and chat.has("rare"):
			if events[index].type == "turn": await wait(0.3)
			if chat.rare != "depth": show_rare(chat, node_of(chat.id))
		elif talks and events[index].type == "turn":
			await wait(0.3)
			hud.speech(node_of(chat.id), chat.line)
	await wait(0.06)
	Engine.time_scale = 1.0
	busy = false
	rolling = false
	terrain.fade_overlay(1.0)
	var wrong := difference()
	if wrong != "":
		drift += 1
		if OS.has_environment("SEABORGS_TEST"): print("DRIFT ", wrong, " after ", events.map(func(e): return e.type))
	sync()
	if battle.winner >= 0:
		await conclude()
		return
	if selected != null and (not selected.alive or selected.acted or selected.team != battle.side):
		var fresh := battle.team(battle.side).filter(func(u): return not u.acted)
		if not fresh.is_empty():
			selected = fresh[0]
			greet(selected)
	if not Pad.on: hover = cell_under(get_viewport().get_mouse_position()) if not auto else NOWHERE
	busy = away()
	refresh()
	settling = true
	settled.emit(events)
	if guided: return
	if away(): hand_over()
	# Whoever lost the last of the crew by their own hand has nothing left to press.
	elif battle.team(battle.side).is_empty(): end_turn()

func conclude() -> void:
	over = true
	terrain.fade_overlay(0.0)
	var champions: Array[Borg] = []
	if battle.winner != Battle.DRAW: champions = battle.team(battle.winner)
	crowd.party(battle.winner)
	Sfx.play("win" if not champions.is_empty() and not lonely_loss() else "lose", 0.0, -2.0)
	await wait(0.5)
	if not champions.is_empty():
		for unit in champions: node_of(unit.id).cheer()
		stage.look_from(node_of(champions[0].id).position + Vector3(0, 0.4, 0), 9.5, 28.0, -20.0)
		if comics:
			var victory: Array[Dictionary] = [{"type": "victory", "id": champions[0].id}]
			var special := rare_chatter(victory, clock(), chance("rare"))
			if special.is_empty(): hud.speech(node_of(champions[0].id), quip("win", champions[0].kind, "", chance("line")))
			else: show_rare(special, node_of(champions[0].id))
	await wait(2.4)
	while paused: await get_tree().process_frame
	finished.emit(battle)

## The only person at the table has just lost to computers.
func lonely_loss() -> bool:
	var people := range(battle.teams).filter(func(who): return (who >= brains.size() or brains[who] < 0) and (link == null or owners[who] == link.me))
	return people.size() == 1 and battle.winner != people[0]

## A number from 0 to 1 for one decision about a joke. With friends it is the same on every computer.
func chance(about: String) -> float:
	return randf() if link == null else rand_from_seed(hash([origin, moment, beat, about]))[0] / 4294967296.0

func pick(list: Array, about: String) -> Variant: return list[mini(int(chance(about) * list.size()), list.size() - 1)]

## Milliseconds between rare jokes. The clocks of two computers differ, so with friends every round counts as one interval.
func clock() -> int: return Time.get_ticks_msec() if link == null else battle.round_no * RARE_INTERVAL_MS

## May the crowd shout now? Over the network once a round and never into somebody's speech.
func fans_free() -> bool:
	if link == null: return crowd.quiet <= 0.0
	if spoken or battle.round_no < fans_round: return false
	fans_round = battle.round_no + 1
	return true

## What has been said already, for a friend who comes back in the middle.
func told() -> Dictionary: return {"lan": lan_joke_shown, "rare": rare_shown.keys(), "next": rare_next_at, "fans": fans_round}

func recall(said: Variant) -> void:
	if not said is Dictionary or not said.get("lan") is bool or not said.get("rare") is Array: return
	if not Link.whole(said.get("next"), 0, 1 << 40) or not Link.whole(said.get("fans"), 0, 1 << 20): return
	lan_joke_shown = said.lan
	for key in said.rare: if key is String and Words.QUIPS.rare.has(key): rare_shown[key] = true
	rare_next_at = said.next
	fans_round = said.fans

## Who says what during an action: at most one of them, and not every time. {} or {"index", "id", "line"}
func chatter(events: Array[Dictionary]) -> Dictionary:
	if not comics and link == null: return {}
	if link != null and not lan_joke_shown:
		for index in events.size():
			var event := events[index]
			if event.type != "turn": continue
			var langouste := battle.team(event.side).filter(func(u): return u.kind == "spiny")
			if langouste.is_empty(): continue
			lan_joke_shown = true
			return {"index": index, "id": langouste[0].id, "line": Words.NET.langusta}
	var special := rare_chatter(events, clock(), chance("rare"))
	if not special.is_empty(): return special
	for wish in Words.CHATTY:
		for index in events.size():
			var event: Dictionary = events[index]
			if event.type != wish[0]: continue
			var id: int = event.get("id", -1)
			if wish[0] == "turn":
				var team := battle.team(event.side)
				if team.is_empty(): continue
				id = pick(team, "speaker").id
			var unit := battle.by_id(id)
			if unit == null or unit.is_charger() or (wish[0] == "tear" and not unit.alive): continue
			if chance("talk " + wish[0]) > wish[1]: break
			if wish[0] == "turn":
				var rival: Array = Words.QUIPS.turn.rival
				# Each language jokes about somebody else; friends hear it only when it fits them all.
				var about: Array = [rival[0]] if link == null else [WordsCs.QUIPS.turn.rival[0], WordsEn.QUIPS.turn.rival[0]]
				if about.all(func(kind): return battle.foes(unit.team).any(func(foe): return foe.kind == kind)) and chance("rival") < 0.25:
					return {"index": index, "id": id, "line": rival[1]}
			return {"index": index, "id": id, "line": quip(wish[0], unit.kind, event.get("kind", ""), chance("line"))}
	return {}

## Optional cultural references share a per-match cooldown and each can be displayed once.
func rare_room() -> bool:
	if link != null: return true      # what is on the screen here is not what is on theirs
	return hud != null and hud.quiet <= 0.0 and hud.speeches.is_empty() and hud.said_time <= 0.0

func show_rare(note: Dictionary, speaker: Node3D) -> void:
	if speaker == null or not rare_room() or (link == null and rare_shown.has(note.rare)): return
	hud.speech(speaker, note.line)
	if link == null: spend(note.rare)

func spend(key: String) -> void:
	rare_shown[key] = true
	rare_next_at = clock() + RARE_INTERVAL_MS

func rare_chatter(events: Array[Dictionary], now: int, roll: float) -> Dictionary:
	if not rare_room() or now < rare_next_at or roll >= RARE_CHANCE: return {}
	var eligible := rare_candidates(events, battle, chance("dory")).filter(func(note): return not rare_shown.has(note.rare))
	if eligible.is_empty(): return {}
	var note: Dictionary = pick(eligible, "which")
	note.line = Words.QUIPS.rare[note.rare]
	if link != null: spend(note.rare)      # whether anybody here sees it or not
	return note

static func rare_candidates(events: Array[Dictionary], state: Battle, roll := randf()) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	for index in events.size():
		var event := events[index]
		if event.type == "turn":
			for unit in state.team(event.side):
				if unit.kind == "lobster": candidates.append({"rare": "crusty", "index": index, "id": unit.id})
				if unit.kind == "crab": candidates.append({"rare": "sebastian", "index": index, "id": unit.id})
			var crew := state.team(event.side)
			if not crew.is_empty(): candidates.append({"rare": "dory", "index": index, "id": crew[mini(int(roll * crew.size()), crew.size() - 1)].id})
			continue
		var unit := state.by_id(event.get("id", -1))
		if event.type == "attract":
			if unit != null and unit.alive and not unit.is_charger(): candidates.append({"rare": "magnet", "index": index, "id": unit.id})
			unit = state.by_id(event.get("victim", -1))
		if unit == null or unit.is_charger() or (not unit.alive and event.type != "fall"): continue
		var key := ""
		var at := index
		match event.type:
			"tear", "attract":
				if event.slot == "claw": key = "zoidberg"
			"snap", "swap":
				if unit.kind == "crab": key = "krabs"
			"stuck": key = "anemone"
			"fall": key = "depth"
			"victory":
				if state.winner == unit.team: key = "barnacle"
			"walk":
				if event.how == "fly": key = "houston"
				elif unit.kind == "crab" and event.how == "walk" and event.path.size() >= 2:
					# A crab walks out of reach of an adjacent enemy.
					if state.foes(unit.team).any(func(foe): return Hex.distance(event.path.front(), foe.pos) == 1 and Hex.distance(event.path.back(), foe.pos) > 1): key = "sideways"
			"attack":
				if event.weapon == "bang": key = "ariel"
				if (event.how == "punch" and unit.kind == "boxer") or event.how == "harpoon" or (unit.kind == "fiddler" and event.how in ["slap", "clap"]):
					# The punch/harpoon joke follows an actual hit, including a torn module.
					for later in range(index + 1, events.size()):
						var result := events[later]
						if result.type == "attack": break
						if result.get("id", -1) == event.victim and (result.type == "tear" or (result.type == "hurt" and result.amount > 0)):
							match event.how:
								"punch": key = "clown"
								"harpoon": key = "nemo"
								_: key = "dance"
							at = later
		if key != "": candidates.append({"rare": key, "index": at, "id": unit.id})
		if key == "clown": candidates.append({"rare": "law", "index": at, "id": unit.id})
	return candidates

## `about` what happened, `kind` who speaks, `what` it was: after coffee nobody talks about anything else.
## `roll` gives the same joke in every language: the longest list of all decides how many there are to draw from.
static func quip(about: String, kind: String, what := "", roll := randf()) -> String:
	var lines: Dictionary = Words.QUIPS[about]
	var drawn := []
	for part in [what] if about == "use" and lines.has(what) else ["any", kind, kind]:
		for i in maxi(WordsCs.QUIPS[about].get(part, []).size(), WordsEn.QUIPS[about].get(part, []).size()): drawn.append([part, i])
	var one: Array = drawn[mini(int(roll * drawn.size()), drawn.size() - 1)]
	var own: Array = lines.get(one[0], lines.any)
	return own[one[1] % own.size()]

## A drawing with a word in it; whoever does not want comics gets the plain word.
func shout(shape: String, at: Vector3, words: Array, plain: String, color: Color, size_value: int) -> void:
	if comics: hud.comic(shape, at, pick(words, "shout " + shape))
	elif plain != "": hud.popup(at, plain, color, size_value)

## One sentence of the ship computer for a whole action, the rarest event wins.
func speak(events: Array[Dictionary], shy := false) -> void:
	if not voice: return
	var heard := {}
	for event in events:
		match event.type:
			"out": heard["charger" if battle.by_id(event.id).is_charger() else "out"] = true
			"tear": heard["lost" if event.lost else event.slot] = true
			"chain": heard["chain"] = event.count
			"fury": if event.full: heard["furious"] = true
			_: heard[event.type] = true
	for limit in [8, 6, 4]:
		if heard.get("chain", 0) >= limit:
			hud.say(Words.CHAINS[limit], true)
			return
	for kind in Words.COMPUTER:
		if not heard.has(kind): continue
		if shy and chance("shy") < 0.6: return
		if kind == "snap" and chance("bored") < 0.5: return
		# The same remark in every language, see quip().
		var many := maxi(WordsCs.COMPUTER[kind].size(), WordsEn.COMPUTER[kind].size())
		hud.say(Words.COMPUTER[kind][mini(int(chance("computer") * many), many - 1) % Words.COMPUTER[kind].size()])
		return

func points_of(cells: Array) -> Array: return cells.map(func(c): return ground(c))

func direction(dir: int) -> Vector3:
	var v := Hex.to_world(Hex.DIRS[posmod(dir, 6)]).normalized()
	return Vector3(v.x, 0, v.y)

## What is on the stage right now; the tests ask when nothing moves for too long.
var heard := Sfx.NOWHERE      # where it sounds from
func sound(label: String, vary := 0.08, volume := 0.0, pitch := 1.0) -> void: Sfx.play(label, vary, volume, pitch, heard)

## One environmental event, one voice. Repeating the same waveform at each
## affected tile would be louder on crowded boards and could clip the mix.
func field_sound(label: String, cells: Array, volume: float) -> void:
	if cells.is_empty(): return
	var centre := Vector3.ZERO
	for cell in cells: centre += ground(cell)
	Sfx.play(label, 0.0, volume, 1.0, centre / cells.size())

var playing := {}
var coming := {}             # and what follows
var by_sea := false          # nobody's doing: vents, currents, boiling water, a crate

func play(event: Dictionary) -> void:
	playing = event
	if event.type in ["erupt", "current", "scald", "boil", "crate"]: by_sea = true
	elif event.type in ["turn", "walk", "attack", "swap", "use", "bang"]: by_sea = false
	crowd.watch(event, battle)
	var node := node_of(event.get("id", -1))
	heard = node.position if node != null else Sfx.NOWHERE
	if fist > 0 and event.type in ["hurt", "held"]:
		if fist == 2:
			node_of(actor_id).strike("punch")
			await wait(0.20)
			land_punch(node_of(actor_id))
		fist = (fist + 1) % 3
	match event.type:
		"walk":
			actor_id = event.id
			var steps := points_of(event.path)
			if event.how == "fly":
				sound("rocket", 0.04, -2.0)
				var jets: Gadget = node.gadgets.get("back")
				fx.trail(jets if jets != null else node, Color(1.0, 0.55, 0.18, 0.8), 0.3 + steps.size() * 0.13, 0.42, true, Gadget.MUZZLE.rocket if jets != null else Vector3(0, 0.35, 0))
				fx.dust(node.position, 16, 1.4)
				fx.light(node.position + Vector3(0, 0.6, 0), Color(1.0, 0.6, 0.25), 7, 4, 0.5)
				await done(node.fly(steps, 0.13 * pace))
				fx.dust(node.position, 14, 1.2)
				Sfx.play("thud", 0.05, -6.0, 1.0, node.global_position)
				stage.shake(0.15)
				return
			if event.how == "roll":
				sound("roll", 0.04, -1.0)
				fx.wake(node, steps.size() * 0.11)
				await done(node.roll(steps, 0.12 * pace))
				return
			if event.how == "hop":
				sound("whoosh", 0.05, -4.0, 1.3)
				fx.dust(node.position, 12, 1.2)
				await done(node.toss(steps[-1], 0.75, 0.30 * pace, 0.0))
				fx.dust(node.position, 8, 0.8)
				Sfx.play("thud", 0.05, -8.0, 1.2, node.global_position)
				return
			if event.how == "plunge":       # the bell holds, so it is the owner who goes
				sound("whoosh", 0.05, -3.0, 1.1)
				fx.wake(node, steps.size() * 0.13)
				await done(node.slide(steps, true))
				fx.dust(node.position, 8, 0.8)
				if coming.get("type", "") not in ["snap", "use"]: unstick(node.muzzle())
				return
			if event.how == "dive":
				sound("burrow", 0.04, -5.0, 1.25)
				fx.dust(node.position, 16, 1.0)
				await done(node.dig())
				fx.dust(steps[-1], 20, 1.4)
				stage.shake(0.12)
				await done(node.rise(steps[-1]))
				node.plant_all()
				return
			if event.how == "burrow":
				fx.dust(steps[-1], 26, 1.8)
				await done(node.rise(steps[-1]))
				node.plant_all()
				fx.dust(node.position, 10, 0.9)
				return
			if event.how == "plow":
				sound("scrape", 0.04, 0.0)
				fx.wake(node, steps.size() * 0.10)
				fx.dust(node.position, 18, 1.6)
				await done(node.walk(steps, 0.09 * pace))
				return
			var foot := "walk_" + battle.by_id(event.id).look()
			for i in steps.size() - 1:
				get_tree().create_timer((i + 0.3) * 0.2 * pace).timeout.connect(func():
					if is_instance_valid(node): Sfx.play(foot, 0.07, -7.0, 1.0, node.position))
			var screw: Gadget = node.gadgets.get("back") if node is BorgActor else null
			var driven := screw != null and screw.kind == "propeller" and screw.running > 0.0
			if driven:       # after the blow it does not walk, it is driven
				Sfx.play("propeller", 0.04, -2.0, 1.0, screw.global_position)
				fx.wake(node, steps.size() * 0.13 * pace)
			var stride: Tween = node.walk(steps, (0.13 if driven else 0.2) * pace)
			# A module lies at the end: it reaches for it while still on the last step.
			if coming.get("type", "") == "snap" and coming.id == event.id: await get_tree().create_timer((steps.size() - 1.5) * 0.2 * pace).timeout
			else: await done(stride)
		"use": await play_use(event, node)
		"snap":
			await snap_on(node, event.slot, event.module, event.id, 0.24 if event.slot == "claw" else 0.44, true)
		"swap":
			var old: Gadget = node.drop(event.slot, self)
			shown[event.id][event.slot] = 0
			if old != null: fly(old, ground(event.at), 0.9, 0.22 * pace, false, event.at)
			await snap_on(node, event.slot, event.took, event.id, 0.24 if event.slot == "claw" else 0.44, true)
			while old != null and not old.resting: await get_tree().process_frame
			mark_loose()
		"attack": await play_attack(event, node)
		"bang": await play_bang(event, node)
		"trade": await play_trade(event, node)
		"fury":
			hud.rage[event.side] = event.now
			if event.full:
				hud.rage_time = 0.9
				sound("ready", 0.0, -4.0)
		"hurt":
			shown[event.id].hp = event.hp
			if node == null: return
			var ours: bool = battle.by_id(event.id).team == battle.side
			node.flash(Color(1, 0.35, 0.2) if ours else Color(1, 0.9, 0.7), 1.0)
			if node is Charger: node.show_life(event.hp)
			else: node.recoil(-direction(battle.by_id(event.id).dir) * 0.6)
			hud.popup(node.position + Vector3(0, 1.0, 0), "−%d" % event.amount, Ui.RED if ours else Ui.PAPER, 50 + event.amount * 8)
			fx.hit(node.position + Vector3(0, 0.45, 0), event.amount)
			fx.bubbles(node.position + Vector3(0, 0.4, 0), 6 + event.amount * 4)
			sound("hit", 0.12, -2.0, 1.15 - event.amount * 0.12)
			var team: int = battle.by_id(event.id).team
			if event.hp == 1 and local(team):
				Sfx.play("danger", 0.0, -8.0)
			stage.shake(0.12 + event.amount * 0.08)
			feel("hit", [event.id], "ouch")
			Pad.strike(team)
			await freeze(0.05 + event.amount * 0.015)
		"loud":      # whoever plays for it, plays now
			# The whole cheer takes two bars and nobody waits for it. A blow in the middle of it gets only a beat.
			var free := Time.get_ticks_msec() >= cheered and Sfx.stream("cheer") != null
			if free:
				cheered = Time.get_ticks_msec() + 3700
				Sfx.hush(3.4)
			sound("cheer" if free else "bass", 0.0)
			for id in event.from:
				var box: Gadget = node_of(id).gadgets.get("back")
				if box == null: continue
				var wave := func(): fx.wave(box.global_position, Color(1.0, 0.30, 0.75, 0.9), 1.9, 0.35)
				wave.call()
				box.running = 1.0
				if free: box.cheer(wave)
		"dug":       # scooped up with everything it was holding on to
			node.bracing = false
			shown[event.id].braced = false
			fx.dust(node.position, 18, 1.5)
			await wait(0.05)
		"held":
			if node == null: return
			fx.bubble(node.position, Color(1.0, 0.86, 0.5))
			hud.popup(node.position + Vector3(0, 1.25, 0), Words.BATTLE.held, Ui.PAPER, 36)
			sound("block")
			feel("", [event.id], "push")
			await wait(0.12)
		"tear": await play_tear(event, node)
		"attract":
			var prey := node_of(event.victim)
			var one := gadget(event.module)
			if prey != null:
				Sfx.play("tear", 0.03, 0.0, 1.0, prey.gadget_point(event.slot))
				feel("tear", [event.victim])
				fx.screws(prey.gadget_point(event.slot), 10)
				shout("tear", prey.gadget_point(event.slot) + Vector3(0, 1.1, 0), Words.SHOUTS.tear, Words.BATTLE.torn, Ui.GOLD, 54)
				prey.drop(event.slot, self)
				shown[event.victim][event.slot] = 0
				prey.recoil(node.position - prey.position)
			fx.wake(one, 0.4)
			var far := 0.24 + 0.07 * Hex.distance(event.from, event.to)
			if event.worn: await snap_on(node, event.slot, event.module, event.id, far)
			else:
				if glows.has(event.module): glows[event.module].visible = false
				await fly(one, ground(event.to), 0.9, far * pace, event.lost, event.to)
			await wait(0.1)
		"bubble":
			node.bracing = false
			shown[event.id].braced = false
			node.enclose(true)
			feel("", [event.id], "push")
			fx.bubbles(node.position + Vector3(0, 0.5, 0), 24, 1.2)
			await wait(0.35)
		"pop":
			node.enclose(false)
			sound("pop", 0.05, 2.0)
			fx.bubbles(node.position + Vector3(0, 0.6, 0), 40, 1.8)
		"stuck":
			shown[event.id].stuck = true
			sound("stuck", 0.05, 0.0)
			feel("", [event.id], "push")
			node.lean = Vector3(0, -0.2, 0)
			hud.popup(node.position + Vector3(0, 1.2, 0), Words.BATTLE.stuck, Ui.PAPER, 40)
			await wait(0.25)
		"burst":
			var plate: Gadget = node.drop("back", self)
			shown[event.id].back = 0
			gadgets.erase(event.module)
			var spot := node.position + Vector3(0, 0.6, 0)
			if plate != null: plate.queue_free()
			sound("shield", 0.02, -6.0)
			sound("crunch", 0.07, -11.0)
			sound("burst", 0.03, 1.0)
			feel("", [event.id], "bump")
			fx.sparks(spot, direction(event.dir) + Vector3.UP * 0.4, 110, 0.6)
			fx.screws(spot, 14)
			fx.wave(node.position, Color(1.0, 0.7, 0.35, 0.9), 1.9)
			fx.bubbles(spot, 30, 1.8)
			shout("crash", spot + Vector3(0, 0.9, 0), Words.SHOUTS.burst, Words.BATTLE.burst, Ui.GOLD, 48)
			stage.shake(0.8, -direction(event.dir))
			await freeze(0.09)
			await wait(0.15)
		"spin":
			var screw: Gadget = node.gadgets.get("back")
			if screw != null: screw.running = 1.0
			hud.popup(node.position + Vector3(0, 1.4, 0), Words.BATTLE.spin, Ui.GOLD, 40)
			fx.bubbles(screw.muzzle() if screw != null else node.position, 10, 0.7)
			Sfx.play("propeller", 0.03, -8.0, 1.2, screw.global_position if screw != null else node.global_position)
			await wait(0.2)
		"again":
			hud.popup(node.position + Vector3(0, 1.4, 0), Words.BATTLE.again, Ui.GOLD, 48)
			node.cheer()
			await wait(0.45)
		"erupt":
			field_sound("erupt", event.cells, 2.0)
			for cell in event.cells: terrain.erupt(cell, fx)
			stage.shake(0.9)
			# Whoever stands beside a vent feels it under the feet, even if nothing moves them.
			feel("", views.keys().filter(func(id): return event.cells.any(func(cell): return Hex.distance(Hex.from_world(Vector2(node_of(id).position.x, node_of(id).position.z)), cell) == 1)), "quake")
			await wait(0.35)
		"slide":
			var points := points_of(event.path)
			fling()
			fx.dust(node.position, 8)
			fx.wake(node, points.size() * 0.13)
			sound("whoosh", 0.08, -4.0, 0.9)
			feel("", [event.id], "push")
			if event.get("over", false):       # over the back of the crayfish first
				await done(node.toss(points[1], 1.9, 0.46 * pace, -1.0))
				fx.dust(node.position, 14, 1.3)
				Sfx.play("thud", 0.04, -2.0, 0.9, node.global_position)
				stage.shake(0.4)
				points = points.slice(1)
			if points.size() > 1: await done(node.slide(points, event.get("pulled", false)))
			fx.dust(node.position, 6, 0.7)
		"bump":
			var way := direction(event.dir)
			var home := node.position
			var lunge: Tween = node.moving()
			lunge.tween_property(node, "position", home + way * 0.36, 0.07 * pace)
			lunge.tween_property(node, "position", home, 0.14 * pace)
			await wait(0.07)
			var at := node.position + way * 0.45 + Vector3(0, 0.35, 0)
			fx.hit(at, 3)
			shout("crash", at + Vector3(0, 0.9, 0), Words.SHOUTS.bump, "", Ui.PAPER, 40)
			fx.dust(at - Vector3(0, 0.3, 0), 10, 1.2)
			Sfx.play("bump", 0.08, 0.0, 1.0, at)
			stage.shake(0.45, way)
			feel("bump", [event.id] + ([event.other] if event.other >= 0 else []))
			node.recoil(-way)
			var other := node_of(event.other)
			if other != null: other.recoil(way)
			await freeze(0.08)
			await wait(0.08)
		"fall":
			for number in event.modules: gadgets.erase(number)
			shown[event.id].alive = false
			views.erase(event.id)
			sound("fall")
			feel("fall", [event.id])
			fx.bubbles(node.position + Vector3(0, 0.2, 0), 30, 1.6, 0.2)
			shout("splash", node.position + Vector3(0, 1.6, 0), Words.SHOUTS.fall, Words.BATTLE.fall, Ui.PAPER, 40)
			slow(0.45, 0.5)
			node.sink()
			await wait(0.55)
		"out": await play_out(event, node)
		"chain":
			if event.count < 3: return
			hud.chain(event.count)
			sound("chain", 0.0, -3.0, 0.9 + minf(event.count, 9) * 0.07)
			await wait(0.25)
		"brace":
			for id in event.ids:
				node_of(id).bracing = true
				shown[id].braced = true
				fx.dust(node_of(id).position, 8)
			sound("brace", 0.0, -4.0)
			await wait(0.22)
		"current":
			field_sound("current", event.moves.map(func(move): return move.from), -2.0)
			feel("", event.moves.filter(func(move): return move.has("id")).map(func(move): return move.id), "push")
			for move in event.moves:
				var one: Node3D = node_of(move.id) if move.has("id") else gadget(move.module)
				fx.wake(one, 0.6 * pace)
				if glows.has(move.get("module", 0)): glows[move.module].visible = false
				var goal := ground(move.to)
				var ride: Tween = one.moving() if one is BorgActor else create_tween()
				ride.tween_property(one, "position", goal, 0.6 * pace).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
				if one is BorgActor: one.tremble = 0.4
			await wait(0.65)
			for move in event.moves:
				if move.has("id"): node_of(move.id).tremble = 0.0
				elif move.lost: sink_module(gadget(move.module))
		"shadow":
			cast_shade()
			if shade != null: heard = shade.position
			sound("shadow", 0.0, -5.0)
			await wait(0.25)
		"crate": await play_crate(event)
		"refit":
			var one := gadget(event.module)
			one.global_position = node.position + Vector3(0, 1.5, 0)
			hud.popup(node.position + Vector3(0, 1.9, 0), Words.BATTLE.pocket, Ui.PAPER, 34)
			await snap_on(node, event.slot, event.module, event.id, 0.34)
		"heal":
			shown[event.id].hp = event.hp
			hud.popup(node.position + Vector3(0, 1.0, 0), "+1", Ui.GOOD, 46)
			fx.bubbles(node.position + Vector3(0, 0.5, 0), 10)
			await wait(0.1)
		"score":
			var unit := battle.by_id(actor_id)
			var at := node_of(actor_id).position if battle.goal == "score" and unit != null and node_of(actor_id) != null else ground(Vector2i.ZERO)
			hud.popup(at + Vector3(0, 1.9, 0), "+%d" % event.points, Ui.SIDES[event.side], 72)
			hud.points[event.side] = event.score[event.side]
			Sfx.play("reward", 0.0, -8.0)
			await wait(0.18)
		"exit":
			hud.banner(Words.BATTLE.exit, Ui.SIDES[0], 1.4)
			node.cheer()
			Sfx.play("reward", 0.0, -4.0)
			await wait(0.9)
		"boil":
			sound("steam", 0.0, -2.0)
			for cell in battle.cells:
				if Hex.distance(cell, Vector2i.ZERO) == event.radius + 1: fx.bubbles(ground(cell), 14, 1.6)
			hud.popup(ground(Vector2i.ZERO) + Vector3(0, 1.6, 0), Words.BATTLE.boil, Ui.RED, 60)
			stage.shake(0.3)
			await wait(0.6)
		"squeeze":
			var hugger := node_of(event.id)
			hugger.strike("squeeze")
			if event.all.is_empty(): return
			sound("press", 0.0, 1.0, 0.85)
			await wait(0.33)
			for id in event.all:
				var next := node_of(id)
				var out := (next.position - hugger.position).normalized()
				fx.hit(next.position - out * 0.3 + Vector3(0, 0.45, 0), 3)
				if next is BorgActor: next.recoil(-out)
			fx.wave(hugger.position + Vector3(0, 0.25, 0), Color(1.0, 0.45, 0.70, 0.9), 2.2, 0.3)
			stage.shake(0.8)
			await freeze(0.07)
		"scald":
			field_sound("steam", event.ids.map(func(id): return battle.by_id(id).pos), 0.0)
			for id in event.ids: fx.bubbles(node_of(id).position, 40, 2.0, 0.2)
			await wait(0.3)
		"join": await play_join(event)
		"turn":
			for unit in battle.team(event.side):
				node_of(unit.id).bracing = false
				shown[unit.id].braced = false
				shown[unit.id].stuck = unit.stuck
			tint_side()
			hud.banner(turn_words(event.side), Ui.SIDES[event.side], 1.1)
			await wait(0.6)

func play_attack(event: Dictionary, node: BorgActor) -> void:
	actor_id = event.id
	node.face(event.dir)
	var prey := node_of(event.victim)
	var way := direction(event.dir)
	if event.weapon == "bang":
		for id in [event.victim] + event.also:
			if battle.by_id(id).team == battle.side: continue
			shown[id].braced = false
			if node_of(id) is BorgActor: node_of(id).bracing = false
	await wait(0.12)
	if event.how in ["shove", "blast", "snip", "punch", "magnet", "bubble", "hammer", "catapult", "torch", "eel", "mortar", "plow", "boom", "whirl", "uppercut", "slap", "clap", "kick", "tow", "press", "hug", "lunge", "skewer", "pinch"]: node.strike(event.how, event.turn)
	match event.how:
		"shove":
			await wait(0.27)
			sound("thud")
			fx.hit(node.position + way * 0.9 + Vector3(0, 0.4, 0), 2)
			stage.shake(0.3, way)
		"blast":
			sound("cock", 0.0, -4.0)
			await wait(0.45)
			var from := node.claw_point()
			sound("snapclaw", 0.03, 2.0)
			fx.jet(from, prey.position + Vector3(0, 0.4, 0), 0.24 * pace)
			stage.shake(0.55, way)
			await freeze(0.05)
			await wait(0.05 * Hex.distance(battle.by_id(event.id).pos, event.at))
		"plow":
			await wait(0.30)
			sound("thud", 0.03, 2.0, 0.8)
			fx.hit(node.position + way * 0.9 + Vector3(0, 0.4, 0), 4)
			fx.dust(node.position + way * 0.6, 24, 1.8)
			stage.shake(0.7, way)
			await freeze(0.06)
		"boom":
			sound("cock", 0.0, -2.0, 0.7)
			await wait(0.48)
			sound("boom", 0.03, 2.0, 0.9)
			sound("snapclaw", 0.03, 2.0, 0.7)
			var middle := node.position + Vector3(0, 0.15, 0)
			fx.light(middle + Vector3(0, 0.8, 0), Color(0.6, 0.95, 1.0), 12, 7, 0.5)
			for i in 3: get_tree().create_timer(i * 0.08 * pace).timeout.connect(func(): fx.wave(middle, Color(0.65, 0.95, 1.0, 0.9), 4.4 - i * 0.7, 0.45))
			fx.bubbles(middle, 60, 2.6, 0.2)
			fx.dust(middle, 30, 2.4)
			stage.shake(1.0)
			await freeze(0.07)
			await wait(0.08)
		"whirl":
			sound("whoosh", 0.03, 2.0, 1.2)
			await wait(0.22)
			sound("slash", 0.03, 2.0)
			fx.wave(node.position + Vector3(0, 0.45, 0), Color(1.0, 0.8, 0.45, 0.9), 2.3, 0.35)
			for id in [event.victim] + event.also:
				var next := node_of(id)
				var out := (next.position - node.position).normalized()
				fx.sparks(next.position - out * 0.4 + Vector3(0, 0.5, 0), (out + Vector3.UP).normalized(), 40)
				fx.hit(next.position + Vector3(0, 0.45, 0), 3)
				if next is BorgActor: next.recoil(out)
			stage.shake(0.8)
			await freeze(0.06)
			await wait(0.12)
		"uppercut":
			await wait(0.32)
			sound("punch", 0.03, 3.0, 0.7)
			sound("boom", 0.03, -4.0, 1.4)
			var chin := prey.position - way * 0.25 + Vector3(0, 0.7, 0)
			fx.hit(chin, 6)
			fx.wave(prey.position + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.5, 0.9), 2.0, 0.3)
			fx.sparks(chin, (way + Vector3.UP).normalized(), 50)
			stage.shake(1.0, way)
			await freeze(0.12)
		"kick":
			await wait(0.24)
			sound("kick", 0.05, 0.0)
			fx.hit(prey.position - way * 0.3 + Vector3(0, 0.45, 0), 3)
			fx.dust(node.position + way * 0.5, 10, 1.0)
			stage.shake(0.4, way)
			await freeze(0.05)
		"tow":     # it warns everybody that it is reversing, and then it does
			sound("tow", 0.0, 0.0)
			await wait(0.72)
			sound("kick", 0.03, 2.0, 0.75)
			fx.hit(prey.position - way * 0.3 + Vector3(0, 0.4, 0), 5)
			fx.wave(node.position + Vector3(0, 0.2, 0), Color(1.0, 0.75, 0.35, 0.9), 2.0, 0.3)
			fx.dust(prey.position, 20, 1.6)
			stage.shake(0.8, -way)
			await freeze(0.08)
		"press":
			sound("press", 0.03, 0.0 if event.hard else -5.0, 1.0 if event.hard else 1.25)
			await wait(0.33)
			fx.hit(prey.position - way * 0.3 + Vector3(0, 0.45, 0), 3 if event.hard else 1)
			if prey is BorgActor: prey.recoil(way)
			if event.hard:     # what is behind has its share in it
				fx.hit(prey.position + way * 0.7 + Vector3(0, 0.35, 0), 3)
				fx.dust(prey.position + way * 0.7, 16, 1.4)
				stage.shake(0.65, way)
				await freeze(0.07)
			else: stage.shake(0.2, way)
		"lunge":
			sound("lunge", 0.04, 0.0)
			await wait(0.28)
			fx.sparks(prey.position - way * 0.25 + Vector3(0, 0.55, 0), (way + Vector3.UP).normalized(), 30)
			fx.hit(prey.position - way * 0.3 + Vector3(0, 0.5, 0), 3)
			stage.shake(0.4, way)
			await freeze(0.06)
		"skewer":
			sound("skewer", 0.0, 0.0)
			await wait(0.50)
			for id in [event.victim] + event.also:
				var next := node_of(id)
				fx.sparks(next.position + Vector3(0, 0.45, 0), (way + Vector3.UP).normalized(), 40)
				fx.hit(next.position + Vector3(0, 0.45, 0), 4)
				if next is BorgActor: next.recoil(way)
			fx.dust(node.position, 16, 1.4)
			stage.shake(0.9, way)
			await freeze(0.10)
			await wait(0.10)
		"pinch":
			sound("pinch", 0.03, 0.0)
			await wait(0.22)
			fx.sparks(prey.position - way * 0.35 + Vector3(0, 0.5, 0), (-way + Vector3.UP).normalized(), 18, 0.2)
			fx.hit(prey.position - way * 0.35 + Vector3(0, 0.5, 0), 1)
			stage.shake(0.15, way)
			await wait(0.08)
		"burrow":     # only the sand shows which way it goes
			sound("burrow", 0.0, 0.0)
			fx.dust(node.position, 30, 1.8)
			node.dig()
			var there := prey.position
			var start := node.position
			for i in 5: get_tree().create_timer((0.30 + i * 0.08) * pace).timeout.connect(func(): fx.dust(start.lerp(there, (i + 1) / 6.0), 7, 0.7))
			await wait(0.75)
			heard = there
			fx.dust(there, 40, 2.4)
			fx.hit(there + Vector3(0, 0.4, 0), 4)
			fx.sparks(there + Vector3(0, 0.3, 0), Vector3.UP, 40)
			if prey is BorgActor: prey.recoil(way)
			stage.shake(0.8, way)
			await freeze(0.08)
		"hug":
			sound("hug", 0.0, 0.0)
			var chest := node.position + Vector3(0, 0.25, 0)
			fx.wave(chest, Color(1.0, 0.45, 0.70, 0.85), 3.6, 0.45)
			await wait(0.42)
		"slap":
			sound("whoosh", 0.05, -2.0, 1.25)
			await wait(0.30)
			sound("slap", 0.05, 1.0)
			fx.hit(prey.position - way * 0.3 + Vector3(0, 0.5, 0), 2)
			stage.shake(0.35, Hex.across(event.dir, event.turn))
			await freeze(0.04)
		"clap":
			sound("cock", 0.0, -4.0, 0.7)
			await wait(0.50)
			sound("clap", 0.0, 2.0)
			var stagefront := node.position + Vector3(0, 0.2, 0)
			for i in 4: get_tree().create_timer(i * 0.09 * pace).timeout.connect(func(): fx.wave(stagefront, Color(0.55, 0.95, 1.0, 0.85) if i % 2 == 0 else Color(1.0, 0.35, 0.65, 0.8), 2.4 + i * 0.35, 0.40))
			fx.dust(stagefront, 22, 1.8)
			for id in [event.victim] + event.also:
				var next := node_of(id)
				if battle.by_id(id).team != battle.side: fx.hit(next.position + Vector3(0, 0.45, 0), 2)
				if next is BorgActor: next.recoil((next.position - node.position).normalized())
			stage.shake(0.9)
			await freeze(0.06)
			await wait(0.10)
		"punch":
			await wait(0.20)
			land_punch(node)
			fist = 1
		"roll":
			node.lean = Vector3(0, -0.16, 0)
			sound("cock", 0.05, -6.0)
			fx.dust(node.position, 12, 1.2)
			await wait(0.18)
		"magnet":
			sound("magnet", 0.03, 0.0)
			var tip := node.muzzle()
			for i in 3: get_tree().create_timer(i * 0.09 * pace).timeout.connect(func(): fx.wave(tip, Color(1.0, 0.30, 0.22, 0.8), 1.3, 0.3))
			await wait(0.42)
		"bubble":
			await wait(0.16)
			sound("bubble", 0.03, 0.0)
			fx.jet(node.muzzle(), prey.position + Vector3(0, 0.5, 0), 0.30 * pace)
			await wait(0.30)
		"catapult":     # gets under it; the catch snaps when it flies, see fling()
			var spring: Gadget = node.gadgets.get("claw")
			if spring != null: spring.press(0.20 * pace)
			await wait(0.26)
			fx.hit(prey.position - way * 0.25 + Vector3(0, 0.25, 0), 3)
			fx.dust(prey.position, 10, 1.1)
			sling = node
			get_tree().create_timer(0.9 * pace).timeout.connect(fling)      # whoever cannot be thrown
		"hammer":
			await wait(0.36)
			sound("thud", 0.03, -1.0, 0.8)
			sound("clang", 0.05, -7.0, 0.7)
			fx.hit(prey.position - way * 0.3 + Vector3(0, 0.5, 0), 4)
			fx.wave(prey.position, Color(1.0, 0.85, 0.5, 0.8), 1.6, 0.3)
			fx.dust(prey.position, 14, 1.4)
			stage.shake(0.6, way)
			await freeze(0.05)
		"torch":
			await wait(0.18)
			var tip := node.muzzle()
			sound("ignite", 0.03, 1.0)
			sound("steam", 0.05, -5.0)
			fx.flame(tip, node.position + way * (Hex.SQRT3 * 2.2) + Vector3(0, 0.95, 0), 0.7 * pace)
			stage.shake(0.25, way)
			await wait(0.30)
			for id in [event.victim] + event.also: node_of(id).recoil(way)
		"eel":
			await wait(0.24)
			sound("buzz", 0.03, 3.0, 1.3)
			var last := {}      # whoever falls apart meanwhile still has a place where the lightning ends
			var chest := func(id: int) -> Vector3:
				var there := node_of(id)
				if is_instance_valid(there): last[id] = there.position + Vector3(0, 0.55, 0)
				return last.get(id, prey.position)
			var struck: int = event.victim
			fx.bolt(node.muzzle, chest.bind(struck), 0.50 * pace, true)
			await wait(0.10)
			heard = chest.call(struck)
			sound("snapclaw", 0.05, -8.0, 1.5)
			prey.recoil(way)
			for id in event.also:
				var next := node_of(id)
				fx.bolt(chest.bind(struck), chest.bind(id), 0.46 * pace, true)
				if next is BorgActor: next.recoil((next.position - prey.position).normalized())
			stage.shake(0.3)
			await wait(0.22)
		"mortar":
			await wait(0.22)
			sound("lob", 0.03, 2.0)
			var mouth := node.muzzle()
			fx.hit(mouth, 1)
			fx.bubbles(mouth, 12)
			fx.shell(mouth, prey.position + Vector3(0, 0.3, 0), 0.55 * pace)
			await wait(0.55)
			heard = prey.position
			sound("boom", 0.04, -3.0, 1.2)
			fx.hit(prey.position + Vector3(0, 0.4, 0), 5)
			fx.wave(prey.position, Color(1.0, 0.6, 0.3, 0.85), 1.7, 0.35)
			fx.dust(prey.position, 16, 1.6)
			stage.shake(0.6)
			await freeze(0.05)
		"snip":
			await wait(0.33)
			sound("snip")
			fx.hit(node.position + way * 0.95 + Vector3(0, 0.45, 0), 2)
		"saw":
			node.strike("saw")
			var saw: Gadget = node.gadgets.claw
			saw.running = 1.0
			sound("chainsaw", 0.03, 0.0)
			await wait(0.30)
			fx.sparks(prey.position - way * 0.4 + Vector3(0, 0.5, 0), (-way + Vector3.UP).normalized(), 60)
			fx.shards(prey.position + Vector3(0, 0.45, 0), Ui.SIDES[battle.by_id(event.victim).team])
			prey.recoil(way)
			stage.shake(0.6)
			await wait(0.32)
			get_tree().create_timer(0.35).timeout.connect(func(): if is_instance_valid(saw): saw.running = 0.0)
		"harpoon":
			node.strike("harpoon")
			await wait(0.17)
			sound("harpoon")
			var gun: Gadget = node.gadgets.claw
			var flight := (0.08 + 0.05 * Hex.distance(battle.by_id(event.id).pos, event.at)) * pace
			fx.tether(gun, prey, flight, 0.65 * pace)
			await get_tree().create_timer(flight).timeout
			heard = prey.position
			sound("snip", 0.05, -4.0, 0.8)
			stage.shake(0.3, -way)
			node.strike("yank")
		"plunger":
			node.strike("plunger")
			await wait(0.18)
			sound("plunger", 0.03)
			var far := Hex.distance(battle.by_id(event.id).pos, event.at)
			var rock := prey == null
			# On the near side of whatever it is, not in the middle.
			var goal := ground(event.at) + Vector3(0, 0.55 if rock else 0.42, 0) - way * (0.62 if rock else 0.45)
			var flight := (0.05 + 0.04 * far) * pace
			bell = fx.pole(node.gadgets.claw, goal, flight)
			await get_tree().create_timer(flight).timeout
			heard = goal
			sound("suck", 0.05)
			fx.bubbles(goal, 12)
			stage.shake(0.25, way)
			if prey != null and battle.by_id(event.victim).team != battle.by_id(event.id).team: prey.recoil(way)
			await wait(0.07)
			if coming.get("type", "") != "walk":      # nowhere to go
				await wait(0.10)
				unstick(goal)

## Everybody has to see who lost their temper.
func play_bang(event: Dictionary, node: BorgActor) -> void:
	actor_id = event.id
	hud.rage[event.side] = 0
	var glow := light_of(event.side)
	var tone := Color(glow.x, glow.y, glow.z).lightened(0.35)
	var before := stage.view()
	if not auto: stage.look_from(stage.focus_target.lerp(node.position, 0.4), stage.distance_target * 0.75, stage.pitch_target - 6.0, stage.orbit_target)
	sound("ult", 0.0, 0.0)
	node.flash(tone, 1.6)
	fx.light(node.position + Vector3(0, 1.0, 0), tone, 10, 5, 0.6)
	fx.bubbles(node.position + Vector3(0, 0.3, 0), 40, 2.0)
	for i in 2: get_tree().create_timer(i * 0.14 * pace).timeout.connect(func(): fx.wave(node.position + Vector3(0, 0.1, 0), Color(tone, 0.9), 1.9, 0.35))
	node.create_tween().tween_property(node, "tremble", 0.0, 0.65 * pace).from(1.4)
	var cry: String = Words.ATTACKS[event.how][0] + "!"
	shout("crash", node.position + Vector3(0, 1.6, 0), [cry], cry, Ui.GOLD, 64)
	feel("bang")
	stage.shake(0.4)
	await wait(0.65)
	if not auto: stage.look_from(before[0], before[1], before[2], before[3])

## Over each other's heads, and everything they wear stays where it was.
func play_trade(event: Dictionary, node: BorgActor) -> void:
	var other: BorgActor = node_of(event.other)
	sound("whoosh", 0.03, 1.0, 0.9)
	feel("", [event.other], "push")
	for one in [node, other]:
		fx.wake(one, 0.55 * pace)
		fx.dust(one.position, 14, 1.3)
	var there := ground(event.to)
	other.toss(ground(event.from), 1.0, 0.5 * pace, -1.0)
	await done(node.toss(there, 2.2, 0.55 * pace, 1.0))
	for one in [node, other]: for slot in ["claw", "back"]: one.drop(slot, self)
	for pair in [[node, event.id, event.mine], [other, event.other, event.theirs]]:
		for index in 2:
			var slot: String = ["claw", "back"][index]
			var number: int = pair[2][index]
			shown[pair[1]][slot] = number
			if number == 0: continue
			release(gadget(number))
			pair[0].wear(slot, gadget(number))
			gadget(number).flash(Color(1.0, 0.95, 0.7), 1.2)
			fx.sparks(pair[0].gadget_point(slot), Vector3.UP, 16, 0.2)
		pair[0].plant_all()
		fx.dust(pair[0].position, 14, 1.2)
	Sfx.play("snap", 0.02, 3.0, 1.0, node.global_position)
	Sfx.play("thud", 0.05, -3.0, 1.0, other.global_position)
	stage.shake(0.4)
	await wait(0.25)

func land_punch(node: BorgActor) -> void:
	var way := Basis(Vector3.UP, node.yaw_target) * Vector3.RIGHT
	Sfx.play("punch", 0.06, 1.0, 1.0, node.global_position + way * 0.95)
	fx.hit(node.position + way * 0.95 + Vector3(0, 0.55, 0), 3)
	fx.wave(node.position + way * 0.95 + Vector3(0, 0.4, 0), Color(1.0, 0.85, 0.6, 0.7), 0.8, 0.2)
	stage.shake(0.3, way)

## The moment the whole game is about: it comes off, time stops, and everybody watches where it lands.
func play_tear(event: Dictionary, node: BorgActor) -> void:
	var at := node.gadget_point(event.slot)
	var one: Gadget = node.drop(event.slot, self)
	shown[event.id][event.slot] = 0
	if one == null: return
	Sfx.play("tear", 0.03, 2.0, 1.0, at)
	feel("tear", [event.id])
	fx.screws(at, 12)
	fx.sparks(at, Vector3.UP, 30)
	fx.bubbles(at, 18, 1.2)
	one.flash(Color(1.0, 0.95, 0.8), 1.4)
	shout("tear", at + Vector3(0, 1.1, 0), Words.SHOUTS.tear, Words.BATTLE.torn, Ui.GOLD, 54)
	stage.shake(0.35)
	var before := stage.view()
	if not auto:
		var close := stage.focus_target.lerp(at, 0.45)
		stage.look_from(close, stage.distance_target * 0.72, stage.pitch_target - 6.0, stage.orbit_target)
	await freeze(0.10)
	slow(0.32, 0.75)
	var far := 0.55 + 0.05 * Hex.distance(event.from, event.to) if not event.lost else 0.6
	var goal := ground(event.to) if event.to != NOWHERE else node.position
	await fly(one, goal, 1.7, far * pace, event.lost, event.to)
	if not auto: stage.look_from(before[0], before[1], before[2], before[3])
	await wait(0.10)

## An arc through the water, then a clang on the floor or nothing but bubbles.
func fly(one: Gadget, to: Vector3, height: float, time: float, lost: bool, cell: Vector2i) -> void:
	var from := one.global_position
	var turn := one.global_rotation
	one.scale = Vector3.ONE * Gadget.LYING
	fx.wake(one, time)
	var tween := create_tween()
	tween.tween_method(func(t: float):
		one.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * height, 0)
		one.rotation = turn + Vector3(t * TAU * 0.6, t * TAU, t * TAU * 1.2) * (1.0 - t * t * 0.4), 0.0, 1.0, time)
	await done(tween)
	if lost:
		sink_module(one)
		return
	lay_down(one, cell)
	fx.dust(to, 14, 1.1)
	heard = to
	sound("clang", 0.08, -1.0, 0.8 if one.kind == "weight" else 1.1)
	stage.shake(0.25)
	var hop := create_tween()
	hop.tween_property(one, "position:y", to.y + 0.22, 0.08 * pace).set_ease(Tween.EASE_OUT)
	hop.tween_property(one, "position:y", to.y, 0.10 * pace).set_ease(Tween.EASE_IN)

func sink_module(one: Gadget) -> void:
	gadgets.erase(one.number)
	heard = one.position
	sound("fall", 0.05, -4.0, 1.4)
	hud.popup(one.position + Vector3(0, 0.6, 0), Words.BATTLE.lost, Ui.PAPER, 36)
	var tween := create_tween()
	tween.tween_property(one, "position:y", -5.0, 0.9).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(one, "rotation:x", 4.0, 0.9)
	tween.tween_callback(one.queue_free)

## From the floor into its socket, by itself or helped by its new owner. The click is the best sound in the game.
func snap_on(node: BorgActor, slot: String, number: int, id: int, time := 0.24, helped := false) -> void:
	var one := gadget(number)
	release(one)
	if glows.has(number):
		glows[number].queue_free()
		glows.erase(number)
	one.resting = false
	var from := one.global_transform.orthonormalized()
	var size := one.scale.x
	var lying := one.model.transform
	if helped: node.pick(slot, time * pace)
	var rise := create_tween()
	rise.tween_method(func(t: float):
		var goal: Transform3D = node.mounts[slot].global_transform.orthonormalized()
		var near := t * t
		var at := from.origin.lerp(goal.origin, near) + Vector3(0, sin(t * PI) * (0.12 if helped else 0.7), 0)
		if helped and slot == "back":
			# Waits for the claw, goes up with it and is let down on the back.
			near = smoothstep(0.42, 1.0, t)
			at = from.origin.lerp(node.claw_point(), smoothstep(0.26, 0.42, t)).lerp(goal.origin, smoothstep(0.74, 1.0, t))
		one.global_transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(goal.basis.get_rotation_quaternion(), near)), at)
		one.scale = Vector3.ONE * lerpf(size, Gadget.WORN[slot] * node.size, near)
		one.model.transform = lying.interpolate_with(Transform3D.IDENTITY, near), 0.0, 1.0, time * pace)
	await done(rise)
	node.wear(slot, one)
	shown[id][slot] = number
	var at := node.gadget_point(slot)
	Sfx.play("snap", 0.02, 3.0, 1.0, at)
	feel("snap", [id])
	fx.light(at, Color(1.0, 0.9, 0.6), 6, 3, 0.25)
	fx.wave(at - Vector3(0, 0.1, 0), Color(1.0, 0.9, 0.55, 0.9), 0.9, 0.25)
	fx.sparks(at, Vector3.UP, 16, 0.2)
	one.flash(Color(1.0, 0.95, 0.7), 1.2)
	hud.popup(at + Vector3(0, 0.6, 0), Words.SHORT[one.kind], Ui.GOLD, 44)
	node.lean = Vector3(0, -0.14, 0)
	await freeze(0.06)
	await wait(0.16)
	if node.motion != null: await done(node.motion)      # the rest of its last step

## A supply disappears inside whoever stepped on it.
func play_use(event: Dictionary, node: BorgActor) -> void:
	var one := gadget(event.module)
	if glows.has(event.module):
		glows[event.module].queue_free()
		glows.erase(event.module)
	gadgets.erase(event.module)
	var from := one.position
	var size := one.scale
	var gulp := create_tween()
	gulp.tween_method(func(t: float):
		one.position = from.lerp(node.position + Vector3(0, 0.7, 0), t) + Vector3(0, sin(t * PI) * 0.6, 0)
		one.rotation.y += 0.12
		one.scale = size * (1.0 - t * t * 0.85), 0.0, 1.0, 0.28 * pace)
	await done(gulp)
	one.queue_free()
	var at := node.position + Vector3(0, 0.6, 0)
	match event.kind:
		"kit":
			shown[event.id].hp = event.hp
			hud.popup(at + Vector3(0, 0.6, 0), "+%d" % event.amount, Ui.GOOD, 56)
		"brew": hud.popup(at + Vector3(0, 0.6, 0), Words.count(event.amount, Words.BATTLE.brew) % event.amount, Ui.GOLD, 40)
		"glue":
			shown[event.id].braced = true
			node.bracing = true
			hud.popup(at + Vector3(0, 0.6, 0), Words.BATTLE.glue, Ui.PAPER, 40)
		"espresso":
			Sfx.play("slurp", 0.05, 0.0, 1.0, at)
			node.create_tween().tween_property(node, "tremble", 0.0, 0.7 * pace).from(1.2)      # that was a strong one
			hud.popup(at + Vector3(0, 0.6, 0), Words.BATTLE.espresso % event.amount, Ui.GOLD, 40)
	Sfx.play("reward", 0.03, -7.0)
	fx.light(at, Color(1.0, 0.5, 0.8), 6, 3, 0.3)
	fx.wave(node.position + Vector3(0, 0.1, 0), Color(1.0, 0.55, 0.85, 0.9), 1.0, 0.3)
	fx.bubbles(at, 16)
	await wait(0.18)

func play_out(event: Dictionary, node: Node3D) -> void:
	shown[event.id].alive = false
	views.erase(event.id)
	feel("", [event.id], "bang")
	if node is Charger:
		sound("boom", 0.05, -1.0)
		sound("powerdown")
		var team := battle.by_id(event.id).team
		if battle.units.filter(func(u): return u.team == team and u.is_charger() and shown.get(u.id, {}).get("alive", false)).size() == 1:
			Sfx.play("danger", 0.0, -4.0)
		fx.sparks(node.position + Vector3(0, 0.8, 0), Vector3.UP, 90, 0.6)
		fx.screws(node.position + Vector3(0, 0.6, 0), 16)
		fx.bubbles(node.position + Vector3(0, 0.6, 0), 50, 2.0, 0.22)
		fx.wave(node.position, Color(0.7, 0.95, 1.0, 0.8), 2.4)
		shout("crash", node.position + Vector3(0, 1.6, 0), Words.SHOUTS.charger, "", Ui.PAPER, 40)
		hud.banner(Words.BATTLE.broken, Ui.SIDES[battle.by_id(event.id).team], 1.2)
		stage.shake(0.9)
		node.die()
		await freeze(0.10)
		await wait(0.5)
		return
	for one in event.dropped:
		var piece: Gadget
		if one.slot == "belt":
			# Out of the pocket: nobody has seen it until now.
			piece = gadget(one.module)
			piece.global_position = node.position + Vector3(0, 0.6, 0)
		else: piece = node.drop(one.slot, self)
		if piece != null: fly(piece, ground(one.to) if one.to != NOWHERE else node.position, 1.5, 0.55 * pace, one.lost, one.to)
	sound("tear", 0.0, -2.0, 0.8)
	sound("pop", 0.0, 2.0)
	fx.screws(node.position + Vector3(0, 0.5, 0), 14)
	fx.bubbles(node.position + Vector3(0, 0.4, 0), 30, 1.6)
	fx.shards(node.position + Vector3(0, 0.5, 0), Ui.SIDES[battle.by_id(event.id).team])
	shout("flash", node.position + Vector3(0, 1.3, 0), Words.SHOUTS.out, Words.BATTLE.out, Ui.PAPER, 46)
	var shell: MeshInstance3D = node.strip()
	var from := shell.position
	var spin := shell.rotation
	var pop := shell.create_tween()
	pop.tween_method(func(t: float):
		shell.position = from + Vector3(0.7 * t, 2.6 * sin(t * PI * 0.62) - 1.2 * t * t, 0.5 * t)
		shell.rotation = spin + Vector3(t * 7.0, t * 3.0, t * 5.0), 0.0, 1.0, 1.3)
	pop.tween_method(func(v: float): shell.set_instance_shader_parameter("dissolve", v), 0.0, 1.0, 0.5)
	pop.tween_callback(shell.queue_free)
	slow(0.4, 0.55)
	await wait(0.25)
	# Home, by the shortest way out.
	var here := Hex.to_world(event.at)
	var way := here.normalized() if here.length() > 0.5 else Vector2(1, 0)
	var steps := [node.position]
	for i in ceili((10.5 - here.length()) / 0.9):
		var p := here + way * (i + 1) * 0.9 + way.orthogonal() * sin(i * 1.4) * 0.35
		steps.append(Vector3(p.x, 0, p.y))
	sound("flee", 0.0, -3.0)
	if comics and chance("swear") < 0.5 and (not spoken if link != null else hud.speeches.is_empty()): hud.speech(node, "")
	node.flee(steps)
	await wait(0.65)

## Somebody else drops in from above.
func play_join(event: Dictionary) -> void:
	var unit := battle.by_id(event.id)
	add_view(unit)
	var node: BorgActor = node_of(unit.id)
	shown[unit.id] = {"hp": unit.hp, "claw": unit.claw, "back": unit.back, "braced": false, "alive": true, "stuck": false}
	for slot in ["claw", "back"]:
		if unit.get(slot) != 0: node.wear(slot, gadget(unit.get(slot)))
	var goal := ground(event.at)
	heard = goal
	node.position = goal + Vector3(0, 7.0, 0)
	node.airborne = true
	fx.wake(node, 0.55 * pace)
	sound("whoosh", 0.05, -3.0, 0.7)
	var drop: Tween = node.moving()
	drop.tween_property(node, "position", goal, 0.55 * pace).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await done(drop)
	node.airborne = false
	node.plant_all()
	node.lean = Vector3(0, -0.2, 0)
	fx.dust(goal, 18, 1.5)
	sound("thud", 0.05, -2.0)
	stage.shake(0.3)
	await wait(0.12)

func play_crate(event: Dictionary) -> void:
	if shade != null: shade.queue_free()
	shade = null
	var goal := ground(event.at)
	var box := Coat.model("crate")
	Coat.dress(box)
	add_child(box)
	fx.wake(box, 0.7 * pace)
	heard = goal
	sound("whoosh", 0.0, -2.0, 0.6)
	var tween := create_tween()
	tween.tween_method(func(t: float):
		box.position = goal + Vector3(0, 9.0 * (1.0 - t * t), 0)
		box.rotation = Vector3(0.3, 1.2, 0.2) * (1.0 - t) * 2.0, 0.0, 1.0, 0.7 * pace)
	await done(tween)
	box.queue_free()
	sound("crate")
	fx.planks(goal + Vector3(0, 0.4, 0))
	fx.dust(goal, 22, 1.7)
	fx.bubbles(goal + Vector3(0, 0.3, 0), 30, 1.6)
	fx.wave(goal, Color(1.0, 0.9, 0.6, 0.8), 1.6)
	stage.shake(0.5)
	lay_down(gadget(event.module), event.at)
	hud.popup(goal + Vector3(0, 0.9, 0), Words.SHORT[battle.kind_of(event.module)], Ui.GOLD, 42)
	await wait(0.35)
