extends SceneTree
## Every rule of the concept on a small board, then whole matches of two bots that check
## after every action that the preview was right and nothing got lost.
## FROM=40 starts at the fortieth match, so that several runs can share the work.
## GAMES=40 Godot --headless --path . -s res://game/tests/rules_test.gd
var bad := 0
var count := 0

func expect(ok: bool, what: String) -> void:
	count += 1
	if not ok:
		bad += 1
		print("FAIL  ", what)

func same(got: Variant, want: Variant, what: String) -> void:
	expect(got == want, "%s: got %s, want %s" % [what, got, want])

## An empty board. Yellow acts; both sides keep somebody far away so that nothing ends early.
func board(game := 1) -> Battle:
	var b := Battle.new()
	b.cells = LevelGen.plain()
	b.game = game
	b.rng.seed = 5      # a crate with a battery must not change what is counted here
	for who in 2:
		b.add_unit("charger", who, LevelGen.mirror(Vector2i(-4, 0), who))
		b.add_unit("charger", who, LevelGen.mirror(Vector2i(-4, 4), who))
		b.add_unit("crab", who, LevelGen.mirror(Vector2i(0, 4), who))
	return b

func go(b: Battle) -> void:
	b.start()
	for unit in b.team(0): unit.steps = 3
	b.take_log()

func types(b: Battle) -> Array: return b.log.map(func(e): return e.type)
func c(x: int, y: int) -> Vector2i: return Vector2i(x, y)

func _initialize() -> void:
	walking(); tearing(); crashing(); landing(); picking(); crates(); supplies(); weapons(); currents(); abyss(); bracing()
	attacks(); refusals(); batteries(); endings(); boards()
	hermits(); boxers(); fiddlers(); crayfish(); isopods(); spinies(); scampis(); holes(); threats(); magnets(); bubbles(); rockets(); propellers(); catapults(); plungers(); speakers(); armours(); bangs(); vents(); anemones(); biomes(); audited()
	matches()
	print("%d checks, %d wrong" % [count, bad])
	print("RULES PASS" if bad == 0 else "RULES FAILED")
	quit(1 if bad else 0)

func walking() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	b.cells[c(1, 0)].t = "rock"
	b.start()
	same(a.steps, 2, "the first turn is one step shorter")
	expect(not b.reachable(a).has(c(1, 0)), "nobody walks into a rock")
	expect(not b.reachable(a).has(c(3, 0)), "three cells are too far in the first turn")
	b.do_move(a, c(0, 1)); b.do_move(a, c(0, 2))
	same(a.steps, 0, "steps can be spent one by one")
	expect(b.reachable(a).is_empty(), "and then they are gone")
	b.end_turn(); b.end_turn()
	same(a.steps, 3, "later turns have three steps")
	var foe := b.add_unit("lobster", 1, c(1, 2))
	expect(b.do_attack(a, "base", foe.pos), "attacks a neighbour")
	expect(b.reachable(a).is_empty() and b.targets(a, "base").is_empty(), "after an attack it neither walks nor attacks")

func tearing() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	var saw := foe.claw
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.claw, 0, "a blow for two takes the claw")
	same(foe.hp, 4, "a torn module softens the blow to one life")
	same(b.loose.get(c(2, 0)), saw, "the module lands behind whoever was hit")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0))
	foe = b.add_unit("lobster", 1, c(1, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, 3, "Snip deals two lives to a victim without a claw module")
	b = board()
	var crab := b.add_unit("crab", 0, c(0, 0))
	foe = b.add_unit("lobster", 1, c(1, 0), "saw")
	go(b)
	b.do_attack(crab, "base", foe.pos, 1)
	expect(foe.claw != 0 and foe.hp == 4, "a blow for one takes no claw")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "saw")
	foe = b.add_unit("lobster", 1, c(1, 0))
	go(b)
	b.do_attack(a, "claw", foe.pos)
	same(foe.hp, 2, "without a claw the saw takes three lives")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "saw")
	foe = b.add_unit("lobster", 1, c(1, 0), "battery")
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.back != 0, "a blow does not take the back")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0))
	foe = b.add_unit("shrimp", 1, c(1, 0), "saw")
	b.add_module("battery"); foe.back = b.modules.size(); foe.hp = 1
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(not foe.alive and b.loose.size() == 2, "whoever is out leaves all modules behind")

func crashing() -> void:
	var b := board()
	var a := b.add_unit("shrimp", 0, c(-2, 0))
	var foe := b.add_unit("shrimp", 1, c(0, 0), "battery")
	var other := b.add_unit("lobster", 1, c(1, 0), "saw")
	b.add_module("weight"); other.back = b.modules.size()
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.back == 0 and other.back == 0, "in a crash of two both lose the back")
	expect(foe.hp == 4 and other.hp == 4, "and one life each")
	expect(other.claw != 0, "a crash does not take the claw")
	same(foe.pos, c(0, 0), "nobody moves when the way is blocked")
	b = board()
	a = b.add_unit("shrimp", 0, c(2, -1))
	foe = b.add_unit("shrimp", 1, c(3, -1), "battery")
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.pos == c(4, -1) and foe.back == 0 and foe.hp == 4, "the rim of the board is a wall")
	same(b.loose.size(), 1, "the back stays on the board")
	b = board()
	a = b.add_unit("shrimp", 0, c(0, 0))
	foe = b.add_unit("lobster", 1, c(3, 0))
	var charger := b.at(c(4, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(charger.hp, 2, "a crash hurts a charger too")

func landing() -> void:
	var b := board()
	b.add_unit("lobster", 1, c(0, 0))
	same(b.landing(c(0, 0), 0), c(1, 0), "a module lands one cell behind")
	b.add_unit("lobster", 1, c(1, 0))
	same(b.landing(c(0, 0), 0), c(0, 1), "clockwise, if somebody is there")
	b.lay(b.add_module("saw"), c(0, 1))
	same(b.landing(c(0, 0), 0), c(-1, 1), "and further, if a module is there")
	b.cells[c(-1, 0)].t = "abyss"
	same(b.landing(c(0, 0), 3), c(-1, 0), "straight into the abyss")
	for dir in 6: b.cells[Hex.neighbor(c(0, 0), dir)].t = "rock"
	same(Hex.distance(b.landing(c(0, 0), 0), c(0, 0)), 2, "all full: the nearest free cell")
	b = board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	b.cells[c(2, 0)].t = "abyss"
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.claw == 0 and b.loose.is_empty(), "in the abyss a module is lost for good")

func picking() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	var saw := b.add_module("saw")
	b.lay(saw, c(1, 0))
	go(b)
	b.do_move(a, c(2, 0))
	expect(a.claw == saw and b.loose.is_empty(), "a free slot fills itself on the way")
	same(types(b), ["walk", "snap", "walk"], "and the view hears about it in order")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "saw")
	var mine := a.claw
	var found := b.add_module("harpoon")
	b.lay(found, c(1, 0))
	go(b)
	b.do_move(a, c(1, 0))
	expect(a.claw == mine and b.swappable(a) == found, "a full slot picks nothing up by itself")
	b.do_swap(a)
	expect(a.claw == found and b.loose[c(1, 0)] == mine, "exchange leaves the old one lying")
	expect(a.steps == 2 and not a.acted, "and costs nothing")
	expect(b.do_attack(a, "claw", c(1, 0)) == false, "there is nobody to harpoon on its own cell")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0))
	b.lay(b.add_module("saw"), c(1, 0))
	go(b)
	same(b.reachable(a)[c(1, 1)][0], c(1, 0), "of equally long ways it takes the one with a module")
	b = board()
	a = b.add_unit("shrimp", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0))
	b.lay(b.add_module("saw"), c(3, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.pos == c(3, 0) and foe.claw == 0, "whoever is shoved onto a module does not get it at once")
	b.end_turn()
	expect(foe.claw != 0 and b.loose.is_empty(), "but at the start of their own turn")

func crates() -> void:
	var b := board()
	b.start()
	expect(not b.crate.is_empty(), "the shadow of the first crate is there from the first round")
	var spot: Vector2i = b.crate.at
	var inside: int = b.crate.module
	b.end_turn()
	expect(b.loose.is_empty() and b.crate.at == spot, "it waits a whole round")
	b.end_turn()
	expect(b.round_no == 2 and b.loose.get(spot) == inside, "and lands where the shadow was")
	expect(b.crate.is_empty(), "round two has no shadow")
	b.end_turn(); b.end_turn()
	expect(b.round_no == 3 and not b.crate.is_empty(), "round three has the next one")
	for game_seed in 40:
		var real := LevelGen.match_for_two(game_seed)
		var far := [99, 99]
		for who in 2:
			for unit in real.team(who): far[who] = mini(far[who], Hex.distance(real.crate.at, unit.pos))
		expect(absi(far[0] - far[1]) <= 1, "crate %d lands about as far from both teams" % game_seed)
	b = board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	b.start()
	b.crate = {"at": a.pos, "module": b.add_module("saw")}
	b.end_turn(); b.end_turn()
	same(b.kind_of(a.claw), "saw", "whoever stands under the crate catches it")
	b = board(0)
	b.start()
	expect(b.crate.is_empty(), "the first game has no crates")

func weapons() -> void:
	# The hammer sends its neighbour straight into whatever is there.
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0), "hammer")
	var foe := b.add_unit("lobster", 1, c(1, 0), "battery")
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.pos == c(3, 0) and foe.hp == 4 and foe.back != 0, "the hammer hurts for one and throws two cells")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "hammer")
	foe = b.add_unit("lobster", 1, c(1, 0), "battery")
	b.cells[c(2, 0)].t = "rock"
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.pos == c(1, 0) and foe.back == 0 and foe.hp == 3, "into a rock it also costs the back")
	# The flame goes through two cells and does not choose.
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "torch")
	foe = b.add_unit("lobster", 1, c(1, 0))
	var pal := b.add_unit("crab", 0, c(2, 0))
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.hp == 3 and pal.hp == 4, "the flame burns the first for two and whoever is behind for one, friends too")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "torch")
	foe = b.add_unit("lobster", 1, c(2, 0), "saw")
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.claw == 0 and foe.hp == 4, "over an empty cell it takes the claw off")
	b.cells[c(-1, 0)].t = "rock"
	b.add_unit("crab", 1, c(-2, 0))
	b.end_turn(); b.end_turn()
	expect(c(-2, 0) not in b.targets(a, "claw"), "a rock stops the flame")
	# Lightning jumps to everybody beside the first one, but never back and never into the own charger.
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "eel")
	foe = b.add_unit("lobster", 1, c(1, 0))
	pal = b.add_unit("crab", 0, c(1, -1))
	var beside := b.add_unit("shrimp", 1, c(2, 0))
	var far := b.add_unit("hermit", 1, c(3, 0))
	var mine := b.add_unit("charger", 0, c(0, 1))
	go(b)
	b.do_attack(a, "claw", foe.pos)
	same([foe.hp, beside.hp, pal.hp, far.hp, a.hp, mine.hp], [4, 4, 4, 5, 5, Defs.CHARGER_HP], "lightning jumps once, to all around")
	# The mortar: exactly three cells, over rocks, in any direction.
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "mortar")
	foe = b.add_unit("lobster", 1, c(1, 2), "saw")
	b.add_unit("crab", 1, c(1, 0))
	b.add_unit("shrimp", 1, c(-2, 0))
	b.cells[c(0, 1)].t = "rock"
	go(b)
	same(b.targets(a, "claw").filter(func(at): return not b.at(at).is_charger()), [c(1, 2)], "the mortar reaches exactly three cells, no more and no less")
	b.do_attack(a, "claw", foe.pos)
	expect(foe.claw == 0 and foe.hp == 4, "and takes the claw from there")

func supplies() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	b.add_unit("shrimp", 1, c(3, 0))
	b.start()
	b.crate = {}
	b.lay(b.add_module("kit"), c(1, 0))
	b.do_move(a, c(1, 0))
	expect(b.loose.has(c(1, 0)) and b.swappable(a) == 0, "whoever is healthy leaves the kit for others and cannot swap it")
	b.end_turn()
	a.hp = 2
	b.end_turn()
	expect(a.hp == 4 and b.loose.is_empty(), "it heals whoever stands on it when their turn starts")
	a.hp = a.max_hp - 1
	b.lay(b.add_module("kit"), c(2, 0))
	b.take_log()
	b.do_move(a, c(2, 0))
	expect(a.hp == a.max_hp and "use" in types(b), "and never above the full number of lives")
	var left := a.steps
	b.lay(b.add_module("brew"), c(2, -1))
	b.do_move(a, c(2, -1))
	same(a.steps, left - 1 + Defs.BREW_STEPS, "the drink gives steps at once")
	b.lay(b.add_module("glue"), c(1, 0))
	b.do_move(a, c(1, 0))
	expect(a.braced and b.can_attack(a, "base"), "the glue braces without costing the attack")
	b.push(a, 0, 2)
	same(a.pos, c(1, 0), "whoever is glued does not budge")
	b.lay(b.add_module("kit"), c(0, 1))
	a.set("claw", b.add_module("magnet"))
	expect(c(0, 1) not in b.targets(a, "claw"), "the magnet leaves supplies alone")
	b = board(2); a = b.add_unit("lobster", 0, c(0, 0)); b.add_unit("shrimp", 1, c(3, 0)); b.start(); b.crate = {}; b.fury_full = Defs.FURY
	b.fury = [3, 0]
	b.lay(b.add_module("espresso"), c(1, 0)); b.take_log()
	b.do_move(a, c(1, 0))
	expect(b.fury[0] == 3 + Defs.ESPRESSO and b.fury[1] == 0 and b.loose.is_empty() and "fury" in types(b), "an espresso brings the whole team closer to a tantrum: %s" % [b.fury])
	b.fury = [Defs.FURY - 1, 0]; b.lay(b.add_module("espresso"), c(1, -1))
	b.do_move(a, c(1, -1))
	expect(b.furious(0) and b.can_attack(a, "bang"), "and the last sip may be enough right away")
	a.steps = 1; b.lay(b.add_module("espresso"), c(0, 0)); b.do_move(a, c(0, 0))
	expect(b.loose.has(c(0, 0)), "whoever is furious already leaves it")
	b = board(1); a = b.add_unit("lobster", 0, c(0, 0)); b.add_unit("shrimp", 1, c(3, 0)); b.start(); b.crate = {}; b.lay(b.add_module("espresso"), c(1, 0)); b.do_move(a, c(1, 0))
	expect(b.loose.has(c(1, 0)) and range(60).all(func(_i): return b.next_drop() != "espresso"), "without tantrums nobody makes any coffee")
	b = board(2)
	b.start()
	for i in Defs.CLUTTER: b.lay(b.add_module("saw"), c(i - 2, 3 if i < 2 else -2))
	for i in 20: expect(b.next_drop() in Defs.SUPPLIES, "a floor full of modules gets no more of them")
	b.loose.clear()
	b.add_unit("crab", 0, c(-3, 0), "saw")
	for i in 40: expect(b.next_drop() != "saw", "what somebody wears comes last")

func currents() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	var foe := b.add_unit("shrimp", 1, c(1, 1))
	b.cells[c(0, 0)].flow = 0
	b.cells[c(1, 0)].flow = 0
	b.cells[c(1, 1)].flow = 1
	var saw := b.add_module("saw")
	b.lay(saw, c(1, 0))
	go(b)
	a.claw = b.add_module("harpoon")
	b.crate = {}
	b.do_attack(a, "claw", foe.pos)
	b.log.clear()
	a.acted = true
	b.end_turn()
	same(a.pos, c(0, 0), "the current waits for the end of the round")
	b.end_turn()
	expect(a.pos == c(1, 0), "it carries whoever attacked")
	same(b.loose.get(c(2, 0)), saw, "and modules, those in front first")
	same(foe.pos, c(1, 1), "but not those who braced")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0))
	b.cells[c(0, 0)].flow = 0
	b.cells[c(1, 0)].t = "abyss"
	b.lay(b.add_module("saw"), c(0, 0))
	go(b)
	b.crate = {}
	a.acted = true
	b.end_turn(); b.end_turn()
	expect(not a.alive and b.loose.is_empty(), "a current into the abyss takes everything")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0))
	b.add_unit("lobster", 1, c(1, 0))
	b.cells[c(0, 0)].flow = 0
	go(b)
	a.acted = true
	b.end_turn(); b.end_turn()
	expect(a.pos == c(0, 0) and a.hp == 5, "a blocked current does nothing")

func abyss() -> void:
	var b := board()
	var a := b.add_unit("shrimp", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	b.cells[c(2, 0)].t = "abyss"
	go(b)
	expect(not b.reachable(a).has(c(2, 0)), "nobody walks into the abyss")
	b.do_attack(a, "base", foe.pos)
	expect(not foe.alive and b.loose.is_empty(), "whoever falls in is gone, modules and all")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "harpoon")
	foe = b.add_unit("lobster", 1, c(3, 0))
	b.cells[c(1, 0)].t = "abyss"
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(not foe.alive, "the harpoon can drag somebody in")

func bracing() -> void:
	var b := board()
	var a := b.add_unit("shrimp", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	b.first = 1
	b.start(); b.end_turn()
	expect(foe.braced, "whoever did not attack braces")
	b.take_log()
	b.do_attack(a, "base", foe.pos)
	expect(foe.pos == c(1, 0) and "held" in types(b), "and cannot be moved")
	var lobster := b.add_unit("lobster", 0, c(0, 1), "saw")
	lobster.steps = 3
	b.do_attack(lobster, "base", foe.pos)
	expect(foe.claw == 0, "a module can be torn off all the same")
	same(foe.hp, 4, "for two minus one, one life goes")
	b.end_turn()
	expect(not foe.braced, "bracing ends with their next turn")
	expect(not a.braced, "whoever attacked is not braced")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "saw")
	foe = b.add_unit("lobster", 1, c(1, 0))
	go(b)
	foe.braced = true
	b.do_attack(a, "claw", foe.pos)
	same(foe.hp, 3, "a braced one loses one life less")
	b = board()
	a = b.add_unit("shrimp", 0, c(-1, 0))
	var thrown := b.add_unit("lobster", 1, c(0, 0))
	foe = b.add_unit("shrimp", 1, c(1, 0), "battery")
	go(b)
	foe.braced = true
	b.do_attack(a, "base", thrown.pos)
	expect(foe.hp == 5 and foe.back == 0 and thrown.hp == 4, "a crash into a braced one takes only the back")
	b = board(0)
	foe = b.add_unit("lobster", 0, c(1, 0))
	b.start(); b.end_turn()
	expect(not foe.braced, "nobody braces in the first game")

## Whoever cannot be hit gets a reason.
func refusals() -> void:
	for want in [["line", c(1, 1)], ["far", c(-4, 1)], ["blocked", c(2, 0)]]:
		var b := board()
		var a := b.add_unit("lobster", 0, c(0, 0), "harpoon")
		b.add_unit("shrimp", 1, want[1])
		if want[0] == "blocked": b.cells[c(1, 0)].t = "rock"
		go(b)
		expect(want[1] not in b.targets(a, "claw"), "the harpoon does not reach %s" % want[1])
		same(b.refusal(a, ["claw", "base"], want[1]), want[0], "why it does not")
		a.acted = true
		same(b.refusal(a, ["claw", "base"], want[1]), "done", "nobody attacks twice")

func attacks() -> void:
	var b := board()
	var crab := b.add_unit("crab", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0))
	go(b)
	var left := b.clone()
	left.do_attack(left.by_id(crab.id), "base", foe.pos, 0)
	same(left.by_id(foe.id).pos, c(2, -1), "the crab shoves to one side")
	b.do_attack(crab, "base", foe.pos, 1)
	same(foe.pos, c(1, 1), "or to the other")
	same(foe.hp, 4, "for one life")
	b = board()
	var shrimp := b.add_unit("shrimp", 0, c(-3, 0))
	foe = b.add_unit("lobster", 1, c(0, 0))
	go(b)
	b.do_attack(shrimp, "base", foe.pos)
	expect(foe.pos == c(2, 0) and foe.hp == 5, "the shrimp throws two cells and hurts nobody by itself")
	b = board()
	shrimp = b.add_unit("shrimp", 0, c(-3, 0))
	foe = b.add_unit("crab", 1, c(0, 0), "weight")
	go(b)
	b.do_attack(shrimp, "base", foe.pos)
	same(foe.pos, c(1, 0), "a weight moves by one cell at most")
	b = board()
	shrimp = b.add_unit("shrimp", 0, c(-3, 0))
	foe = b.add_unit("lobster", 1, c(0, 0))
	b.cells[c(-1, 0)].t = "rock"
	go(b)
	expect(b.targets(shrimp, "base").is_empty(), "rocks stop the wave")
	b = board()
	var hunter := b.add_unit("lobster", 0, c(-3, 0), "harpoon")
	foe = b.add_unit("lobster", 1, c(0, 0))
	go(b)
	b.do_attack(hunter, "claw", foe.pos)
	expect(foe.pos == c(-2, 0) and foe.hp == 4, "the harpoon hurts for one and drags all the way")
	b = board()
	hunter = b.add_unit("lobster", 0, c(3, 0), "saw")
	shrimp = b.add_unit("shrimp", 0, c(2, 0))
	go(b)
	expect(c(4, 0) in b.targets(hunter, "claw") and b.targets(shrimp, "base") == [c(3, 0)], "chargers can be cut, not blown away")
	b.do_attack(hunter, "claw", c(4, 0))
	same(b.chargers(1).size(), 1, "a saw finishes a charger at once")
	expect(b.targets(b.team(0)[0], "claw").is_empty(), "no module, no second attack")

func hermits() -> void:
	var b := board()
	var a := b.add_unit("hermit", 0, c(-3, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0))
	b.lay(b.add_module("saw"), c(-1, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(a.pos == c(0, 0) and foe.pos == c(2, 0) and foe.hp == 5, "the hermit rolls three cells and shoves whom it hits")
	expect(a.claw != 0, "and picks up what it rolls over")
	b = board()
	a = b.add_unit("hermit", 0, c(-3, 0))
	b.add_unit("lobster", 1, c(0, 0))
	b.cells[c(-1, 0)].t = "abyss"
	go(b)
	expect(b.targets(a, "base").is_empty(), "it does not roll over the abyss")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0))
	var mate := b.add_unit("lobster", 0, c(2, 0))
	foe = b.add_unit("hermit", 1, c(1, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, 4, "the first blow in a round hurts the hermit one less")
	b.do_attack(mate, "base", foe.pos)
	same(foe.hp, 2, "the second one hurts in full")
	b.end_turn(); b.end_turn()
	expect(not foe.guard, "and the tin is ready again")

func fiddlers() -> void:
	# c(1, 0) is direction 0; round to the side of turn 1 come c(0, 1), c(-1, 1), c(-1, 0).
	var b := board()
	var a := b.add_unit("fiddler", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0))
	go(b)
	same(b.sides(a, "base", foe.pos), [0, 1] as Array[int], "the slap goes round either way")
	b.do_attack(a, "base", foe.pos, 1)
	expect(foe.hp == 4 and foe.pos == c(0, 1), "one cell round the fiddler: %s" % foe.pos)
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
	go(b)
	b.do_attack(a, "base", foe.pos, 0)
	same(foe.pos, c(1, -1), "and the other way")
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0), "weight")
	go(b)
	b.do_attack(a, "base", foe.pos, 1)
	same(foe.pos, c(0, 1), "not even a weight stops one cell")
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
	foe.braced = true
	go(b)
	foe.braced = true
	b.do_attack(a, "base", foe.pos, 1)
	expect(foe.pos == c(1, 0) and foe.hp == 5, "nobody braced is turned")
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
	b.cells[c(0, 1)].t = "abyss"
	go(b)
	b.do_attack(a, "base", foe.pos, 1)
	expect(not foe.alive, "the abyss lies on the way round")
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0), "battery")
	b.cells[c(0, 1)].t = "rock"
	go(b)
	b.do_attack(a, "base", foe.pos, 1)
	expect(foe.pos == c(1, 0) and foe.hp == 3 and foe.back == 0, "a rock on the way round is a crash")
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
	go(b)
	foe.bubbled = true
	b.do_attack(a, "base", foe.pos, 1)
	expect(foe.pos.x == -Defs.RADIUS + 1 or not foe.bubbled, "a bubble slips off and flies straight: %s" % foe.pos)
	b = board()
	a = b.add_unit("fiddler", 0, c(0, 0))
	var mate := b.add_unit("lobster", 0, c(1, 0))
	go(b)
	b.do_attack(a, "base", mate.pos, 1)
	expect(mate.pos == c(0, 1) and mate.hp == 4, "a friend may be passed round, too")

func crayfish() -> void:
	var b := board()
	var a := b.add_unit("crayfish", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == 4 and foe.claw == 0 and foe.pos == c(1, 0), "the kick tears the claw off and moves nobody else")
	expect(a.pos == c(-1, 0) and a.dir == 0 and a.acted, "and the crayfish jumps back, still looking there")
	for what in ["rock", "abyss", "unit", "stuck"]:
		b = board()
		a = b.add_unit("crayfish", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0), "saw")
		if what in ["rock", "abyss"]: b.cells[c(-1, 0)].t = what
		if what == "unit": b.add_unit("lobster", 0, c(-1, 0))
		go(b)
		if what == "stuck": a.stuck = true
		b.do_attack(a, "base", foe.pos)
		expect(a.pos == c(0, 0) and a.alive and foe.hp == 4 and foe.claw != 0, "with nowhere to jump the kick is weak: " + what)
	b = board()
	a = b.add_unit("crayfish", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
	b.loose[c(-1, 0)] = b.add_module("saw")
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(a.pos == c(-1, 0) and b.kind_of(a.claw) == "saw" and a.dir == 0, "what lies behind it is picked up")
	b = board()
	a = b.add_unit("crayfish", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0), "armor"); a.hp = 1
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(not a.alive and foe.hp == 5, "a knocked out crayfish jumps nowhere")

func isopods() -> void:
	var b := board()
	var a := b.add_unit("isopod", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0))
	b.start()
	expect(a.hp == 7 and a.steps == 2, "the isopod is tough and slow")
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == 4 and foe.pos == c(1, 0), "in the open the press only pinches")
	for what in ["rock", "friend", "foe", "charger"]:
		b = board()
		a = b.add_unit("isopod", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
		if what == "rock": b.cells[c(2, 0)].t = what
		elif what == "charger": b.add_unit("charger", 1, c(2, 0))
		else: b.add_unit("crab", 0 if what == "friend" else 1, c(2, 0))
		go(b)
		b.do_attack(a, "base", foe.pos)
		expect(foe.hp == 2 and (b.at(c(2, 0)) == null or b.at(c(2, 0)).hp == b.at(c(2, 0)).max_hp), "against something hard it crushes: " + what)
	b = board()
	var rim := c(Defs.RADIUS, -2)
	a = b.add_unit("isopod", 0, rim - c(1, 0)); foe = b.add_unit("lobster", 1, rim)
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, 2, "the rim of the board is as hard as a rock")
	b = board()
	b.cells[c(2, 0)].t = "abyss"
	a = b.add_unit("isopod", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, 4, "there is nothing hard about an abyss")
	b = board()
	a = b.add_unit("isopod", 0, c(0, 0), "battery"); b.add_unit("lobster", 1, c(3, 0))
	b.start()
	same(a.steps, 3, "a battery helps the slow one, too")

func spinies() -> void:
	var b := board()
	var a := b.add_unit("spiny", 0, c(0, 0))
	var close := b.add_unit("lobster", 1, c(1, 0))
	var foe := b.add_unit("lobster", 1, c(2, 0), "saw")
	b.add_unit("lobster", 0, c(-2, 0)); b.add_unit("lobster", 1, c(1, 1)); var post := b.add_unit("charger", 1, c(0, 2))
	b.cells[c(0, 1)].t = "abyss"
	go(b)
	var list := b.targets(a, "base")
	expect(list.size() == 2 and foe.pos in list and post.pos in list, "the lance reaches exactly two cells, over animals and the abyss: %s" % [list])
	same(b.refusal(a, ["base"], close.pos), "near", "a neighbour is too close")
	same(b.refusal(a, ["base"], c(1, 1)), "line", "and only in line")
	expect(not b.do_attack(a, "base", close.pos), "so nothing happens to it")
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == 4 and foe.claw == 0 and close.hp == 5 and foe.pos == c(2, 0) and a.pos == c(0, 0), "it tears a claw off and touches nobody on the way")
	b = board()
	a = b.add_unit("spiny", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(2, 0)); b.cells[c(1, 0)].t = "rock"
	go(b)
	expect(b.targets(a, "base").is_empty(), "not through a rock")
	same(b.refusal(a, ["base"], foe.pos), "blocked", "and it says so")
	b = board()
	a = b.add_unit("spiny", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(2, 0), "armor")
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == 5 and foe.back == 0 and a.hp == a.max_hp, "armor does not reach back that far")

func boxers() -> void:
	var b := board()
	var a := b.add_unit("boxer", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == 3 and foe.claw != 0 and a.acted, "the boxer hits twice for one and tears nothing off")
	b = board()
	a = b.add_unit("boxer", 0, c(0, 0))
	foe = b.add_unit("lobster", 1, c(1, 0))
	var next := b.add_unit("lobster", 1, c(0, 2))
	foe.hp = 2
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(not foe.alive and not a.acted and a.steps == 1, "after a knockout it goes on, with one step")
	b.do_move(a, c(0, 1))
	expect(b.do_attack(a, "base", next.pos) and next.hp == 3 and a.acted, "and attacks again")

func magnets() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0), "magnet")
	var foe := b.add_unit("crab", 1, c(1, 2), "weight")
	var iron := foe.back
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.back == 0 and a.back == iron and foe.hp == 5 and b.tears[0] == 1, "the magnet takes a back, not only in a straight line")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "magnet")
	a.back = b.add_module("battery")
	foe = b.add_unit("crab", 1, c(3, 0), "weight")
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.back == 0 and b.loose.has(c(1, 0)), "with a full back it lands beside the puller")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "magnet")
	b.lay(b.add_module("rocket"), c(2, 2))
	go(b)
	b.do_attack(a, "claw", c(2, 2))
	expect(b.kind_of(a.back) == "rocket" and b.loose.is_empty() and a.acted, "a loose module comes from four cells")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "magnet")
	b.add_unit("crab", 1, c(1, 0))
	b.add_unit("crab", 0, c(0, 1), "weight")
	go(b)
	expect(b.targets(a, "claw").is_empty(), "nothing to take from bare backs and friends")

func bubbles() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(-3, 0), "bubble")
	var shrimp := b.add_unit("shrimp", 0, c(-1, 0))
	var foe := b.add_unit("lobster", 1, c(0, 0), "battery")
	a.pos = c(0, -2)
	go(b)
	foe.braced = true
	b.do_attack(a, "claw", foe.pos)
	expect(foe.bubbled and not foe.braced and foe.hp == 5, "a bubble lifts even a braced one")
	expect(foe.pos not in b.targets(a, "claw"), "nobody needs two bubbles")
	b.do_attack(shrimp, "base", foe.pos)
	expect(foe.pos == c(3, 0) and foe.hp == 4 and foe.back == 0 and not foe.bubbled, "a shove sends it to the first obstacle, there it pops")
	b = board()
	foe = b.add_unit("lobster", 0, c(0, 0))
	go(b)
	foe.bubbled = true
	b.end_turn()
	expect(not foe.braced and not foe.bubbled, "in a bubble nobody braces; it lasts until the end of their turn")
	b = board()
	shrimp = b.add_unit("shrimp", 0, c(-1, 0))
	foe = b.add_unit("lobster", 1, c(0, 0), "weight")
	go(b)
	foe.bubbled = true
	b.do_attack(shrimp, "base", foe.pos)
	same(foe.pos, c(1, 0), "a weight holds even in a bubble")

func rockets() -> void:
	var b := board()
	var a := b.add_unit("boxer", 0, c(0, 0), "rocket")
	b.cells[c(1, 0)].t = "abyss"
	b.add_unit("lobster", 1, c(2, 0))
	b.lay(b.add_module("saw"), c(2, 0))
	go(b)
	expect(b.reachable(a).has(c(3, 0)) and not b.reachable(a).has(c(1, 0)) and not b.reachable(a).has(c(2, 0)), "a rocket flies over everything but lands on free floor")
	b.do_move(a, c(3, 0))
	expect(a.pos == c(3, 0) and a.claw == 0 and b.loose.has(c(2, 0)), "and takes nothing from under others")
	expect(not b.reachable(a).has(c(5, 0)), "it does not leave the board")

func scampis() -> void:
	var set_up := func(at: Vector2i, own := "", theirs := "") -> Array:
		var b := board()
		var a := b.add_unit("scampi", 0, c(0, 0), own); var foe := b.add_unit("crab", 1, at, theirs); go(b)
		b.fury_full = 4
		b.fury = [4, 4]
		return [b, a, foe]
	var s: Array = set_up.call(c(1, 0), "", "saw")
	s[0].do_attack(s[1], "base", s[2].pos)
	expect(s[0].kind_of(s[1].claw) == "saw" and s[2].claw == 0 and s[2].hp == Defs.BORGS.crab.hp - 1 and s[0].tears[0] == 1, "an empty claw takes the saw: %d" % s[2].hp)
	s = set_up.call(c(1, 0), "hammer", "saw")
	s[0].do_attack(s[1], "base", s[2].pos)
	expect(s[0].kind_of(s[1].claw) == "hammer" and s[0].kind_of(s[2].claw) == "saw", "a full one only pinches")
	s = set_up.call(c(1, 0), "", "armor")
	s[0].do_attack(s[1], "base", s[2].pos)
	expect(s[2].back == 0 and s[1].back == 0 and s[2].hp == Defs.BORGS.crab.hp, "armour is there first")
	s = set_up.call(c(1, 1)); s[0].cells[c(1, 0)].t = "rock"; s[0].cells[c(0, 1)].t = "rock"
	expect(s[2].pos in s[0].targets(s[1], "bang"), "it digs under anything, in any direction")
	s[0].do_attack(s[1], "bang", s[2].pos)
	expect(s[1].pos == c(1, 1) and s[2].hp == Defs.BORGS.crab.hp - 3 and s[1].alive and Hex.distance(s[2].pos, c(1, 1)) == 2, "and comes up where the other one stood: %s %s %d" % [s[1].pos, s[2].pos, s[2].hp])
	s = set_up.call(c(3, 0)); s[0].cells[c(4, 0)].t = "rock"
	s[0].do_attack(s[1], "bang", s[2].pos)
	expect(s[2].pos == c(3, 0) and s[1].pos == c(2, 0), "beside whoever cannot go anywhere: %s" % s[1].pos)
	s = set_up.call(c(1, 0)); s[0].cells[c(2, 0)].t = "rock"
	s[0].do_attack(s[1], "bang", s[2].pos)
	expect(s[1].pos == c(0, 0) and s[2].pos == c(1, 0), "a neighbour that stays leaves her where she was")
	s = set_up.call(c(3, 0), "", "armor")
	s[0].do_attack(s[1], "bang", s[2].pos)
	expect(s[1].hp == Defs.SCAMPI.hp and s[2].back == 0, "nothing gets at her under the sand")
	s = set_up.call(c(3, 0)); s[1].stuck = true
	expect(s[0].targets(s[1], "bang").is_empty(), "whoever is stuck cannot dig")
	s = set_up.call(c(3, 0)); s[2].boss = true
	expect(s[2].pos not in s[0].targets(s[1], "bang"), "nobody digs under the manager")
	s = set_up.call(c(2, 0)); s[0].cells[c(3, 0)].t = "abyss"
	s[0].do_attack(s[1], "bang", s[2].pos)
	expect(not s[2].alive and s[1].alive and s[1].pos == c(2, 0), "over the edge with it")

func catapults() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0), "catapult")
	var foe := b.add_unit("crab", 1, c(1, 0))
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.pos == c(-1, 0) and foe.hp == Defs.BORGS.crab.hp - 1 and a.acted, "over its back, right behind: %s %d" % [foe.pos, foe.hp])
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); foe = b.add_unit("crab", 1, c(1, 0)); foe.braced = true; go(b); foe.braced = true
	b.do_attack(a, "claw", foe.pos)
	expect(not foe.braced and foe.pos == c(-1, 0) and foe.hp == Defs.BORGS.crab.hp - 1 and "dug" in types(b) and not "held" in types(b), "bracing does not help: %s" % foe.pos)
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); foe = b.add_unit("crab", 1, c(1, 0), "weight"); go(b)
	b.do_attack(a, "claw", foe.pos)
	same(foe.pos, c(-1, 0), "a weight changes nothing")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); foe = b.add_unit("crab", 1, c(1, 0)); b.cells[c(-1, 0)].t = "abyss"; go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(not foe.alive and a.alive, "straight into the abyss")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); foe = b.add_unit("crab", 1, c(1, 0), "battery"); b.cells[c(-1, 0)].t = "rock"; go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.pos == c(1, 0) and foe.back == 0, "a rock behind you: back where it was, without the back: %s" % foe.pos)
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); var pal := b.add_unit("crab", 0, c(1, 0)); foe = b.add_unit("crab", 1, c(4, 0)); go(b)
	b.do_attack(a, "claw", pal.pos)
	expect(pal.hp == Defs.BORGS.crab.hp and pal.pos == c(-1, 0) and pal.steps == 3, "a friend flies for free and may still walk")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "catapult"); foe = b.add_unit("crab", 1, c(1, 0)); foe.boss = true; go(b); foe.braced = true
	b.do_attack(a, "claw", foe.pos)
	expect(foe.pos == c(1, 0) and foe.braced, "nobody throws the manager")

func plungers() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(-2, 0), "plunger"); var foe := b.add_unit("crab", 1, c(1, 0)); foe.braced = true; go(b); foe.braced = false
	b.cells[c(-1, 0)].t = "abyss"
	b.do_attack(a, "claw", foe.pos)
	expect(a.pos == c(0, 0) and foe.pos == c(1, 0) and foe.hp == Defs.BORGS.crab.hp - 1 and a.acted and a.alive, "over the abyss right to whoever it holds: %s %d" % [a.pos, foe.hp])
	b = board(); a = b.add_unit("lobster", 0, c(-2, 0), "plunger"); foe = b.add_unit("crab", 1, c(1, 0)); go(b); b.cells[c(0, 0)].t = "abyss"
	b.do_attack(a, "claw", foe.pos)
	expect(a.pos == c(-1, 0) and a.alive and foe.hp == Defs.BORGS.crab.hp - 1, "it never lands in the abyss: %s" % a.pos)
	b = board(); a = b.add_unit("lobster", 0, c(-2, 0), "plunger"); foe = b.add_unit("crab", 1, c(3, 3)); go(b); b.cells[c(1, 0)].t = "rock"; b.cells[c(-2, 1)].t = "rock"
	expect(c(1, 0) in b.targets(a, "claw") and c(-2, 1) not in b.targets(a, "claw"), "a rock holds, but not the one beside it: %s" % [b.targets(a, "claw")])
	b.do_attack(a, "claw", c(1, 0))
	expect(a.pos == c(0, 0) and a.acted, "and pulls it there: %s" % a.pos)
	b = board(); a = b.add_unit("lobster", 0, c(-2, 0), "plunger"); var pal := b.add_unit("crab", 0, c(0, 0)); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "claw", pal.pos)
	expect(a.pos == c(-1, 0) and pal.hp == Defs.BORGS.crab.hp and foe.hp == Defs.BORGS.crab.hp, "a friend holds for free")
	b = board(); a = b.add_unit("lobster", 0, c(-2, 0), "plunger"); foe = b.add_unit("crab", 1, c(1, 0)); go(b); a.stuck = true
	b.do_attack(a, "claw", foe.pos)
	expect(a.pos == c(-2, 0) and foe.hp == Defs.BORGS.crab.hp - 1, "whoever is stuck stays, but hits")
	b = board(); a = b.add_unit("lobster", 0, c(-2, 0), "plunger"); foe = b.add_unit("crab", 1, c(0, 0), "armor"); go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(foe.back == 0 and foe.hp == Defs.BORGS.crab.hp and a.hp == Defs.BORGS.lobster.hp - Defs.ARMOR_RETURN, "right up to the armour, and that hurts")

func speakers() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0)); var pal := b.add_unit("shrimp", 0, c(0, 1), "speaker")
	var foe := b.add_unit("crab", 1, c(1, 0))
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == Defs.BORGS.crab.hp - 3 and "loud" in types(b), "beside the box a snip is for three: %d" % foe.hp)
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "speaker"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, Defs.BORGS.crab.hp - 2, "its own box is no help")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0)); b.add_unit("shrimp", 0, c(0, 1), "speaker"); b.add_unit("hermit", 0, c(-1, 0), "speaker"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, Defs.BORGS.crab.hp - 3, "two boxes are not louder")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0)); b.add_unit("shrimp", 0, c(-2, 0), "speaker"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, Defs.BORGS.crab.hp - 2, "too far to hear")
	b = board(); a = b.add_unit("boxer", 0, c(0, 0)); b.add_unit("shrimp", 0, c(0, 1), "speaker"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", foe.pos)
	same(foe.hp, Defs.BORGS.crab.hp - 3, "the boxer has one loud blow and one plain")
	b = board(); a = b.add_unit("shrimp", 0, c(0, 0)); b.add_unit("lobster", 0, c(0, 1), "speaker"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == Defs.BORGS.crab.hp and not "loud" in types(b), "a blast stays a blast")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "hammer"); b.add_unit("shrimp", 0, c(0, 1), "speaker"); pal = b.add_unit("crab", 0, c(1, 0)); b.add_unit("crab", 1, c(4, -2)); go(b)
	b.do_attack(a, "claw", pal.pos)
	same(pal.hp, Defs.BORGS.crab.hp - 1, "friends are not hit harder")
	var set := angry("crayfish"); b = set[0]; a = set[1]
	b.add_unit("shrimp", 0, c(0, 1), "speaker"); foe = b.add_unit("lobster", 1, c(1, 0))
	b.do_attack(a, "bang", foe.pos)
	same(foe.hp, 2, "a bang is loud enough")
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	expect(range(200).all(func(_i): return LevelGen.random_crew(rng, 1)[0].module != "speaker"), "nobody plays for themselves")

func propellers() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0), "propeller")
	var foe := b.add_unit("crab", 1, c(1, 0), "saw")
	go(b)
	same(b.targets(a, "base"), [c(1, 0)] as Array[Vector2i], "it may hit")
	b.do_attack(a, "base", c(1, 0))
	expect(not a.acted and a.steps == 3 and "spin" in types(b), "a propeller keeps the steps after the blow")
	same(a.budget(), Vector2i(3, 0), "but no other attack")
	expect(b.targets(a, "base").is_empty() and b.refusal(a, ["base"], c(1, 0)) == "done", "and says so")
	expect(b.do_move(a, c(2, 0)) and b.kind_of(a.claw) == "saw", "it takes what it tore off")
	expect(b.targets(a, "claw").is_empty(), "a new weapon is not a new attack")
	expect(a.acted and a.steps == 0, "with the last step it is done")
	b.end_turn()
	expect(not a.braced, "whoever hit does not dig in")
	# Steps walked before are gone.
	b = board(); a = b.add_unit("lobster", 0, c(-2, 0), "propeller"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_move(a, c(0, 0)); b.do_attack(a, "base", c(1, 0))
	expect(a.steps == 1 and not a.acted and b.reachable(a).has(c(0, 1)) and not b.reachable(a).has(c(0, 2)), "only the rest is left")
	# Nothing left: done at once, and no whirring.
	b = board(); a = b.add_unit("lobster", 0, c(-3, 0), "propeller"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_move(a, c(0, 0)); b.take_log(); b.do_attack(a, "base", c(1, 0))
	expect(a.acted and "spin" not in types(b), "without steps there is nothing to drive")
	# Swapped for something else on the way it stops.
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "propeller"); foe = b.add_unit("crab", 1, c(1, 0)); b.lay(b.add_module("weight"), c(0, 1)); go(b)
	b.do_attack(a, "base", c(1, 0)); b.do_move(a, c(0, 1))
	expect(b.do_swap(a) and a.acted and a.steps == 0, "without it the turn is over")
	# The boxer still goes again after a knock-out, with all it had.
	b = board(); a = b.add_unit("boxer", 0, c(0, 0), "propeller"); foe = b.add_unit("shrimp", 1, c(1, 0)); foe.hp = 1; go(b)
	b.do_attack(a, "base", c(1, 0))
	same(a.budget(), Vector2i(3, 1), "the boxer keeps the steps and gets another round")
	# Everybody else is done after the blow as before.
	b = board(); a = b.add_unit("lobster", 0, c(0, 0), "battery"); foe = b.add_unit("crab", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", c(1, 0))
	expect(a.acted and a.steps == 0, "no propeller, no way out")

func armours() -> void:
	var b := board()
	var a := b.add_unit("shrimp", 0, c(-2, 0))
	var foe := b.add_unit("lobster", 1, c(0, 0))
	var tank := b.add_unit("hermit", 1, c(1, 0), "armor")
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.hp == 2 and tank.hp == 5, "whoever crashes into the armour gets one for the crash and two more")
	expect(tank.back == 0 and b.loose.is_empty(), "and the armour is used up")
	b = board()
	a = b.add_unit("shrimp", 0, c(2, 0))
	tank = b.add_unit("hermit", 1, c(3, 0), "armor")
	b.at(c(4, 0)).pos = c(4, -1)
	b.cells[c(4, 0)].t = "rock"
	go(b)
	b.do_attack(a, "base", tank.pos)
	expect(tank.back == 0 and tank.hp == 4 and b.loose.size() == 1, "thrown against a rock it just comes off")
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "saw")
	tank = b.add_unit("crab", 1, c(1, 0), "armor")
	tank.claw = b.add_module("magnet")
	go(b)
	b.do_attack(a, "claw", tank.pos)
	expect(tank.hp == 5 and tank.claw != 0 and tank.back == 0 and b.loose.is_empty(), "the armour swallows the first blow whole")
	expect(a.hp == 4 and a.claw != 0, "and gives one back to whoever stands beside")
	b.end_turn(); b.end_turn()
	b.do_attack(a, "claw", tank.pos)
	expect(tank.claw == 0 and a.hp == 4, "but only once")
	b = board()
	a = b.add_unit("lobster", 0, c(-2, 0), "harpoon")
	tank = b.add_unit("crab", 1, c(1, 0), "armor")
	go(b)
	b.do_attack(a, "claw", tank.pos)
	expect(tank.hp == 5 and tank.back == 0 and a.hp == 5 and tank.pos == c(-1, 0), "from afar nothing comes back, and the harpoon still drags")
	b = board()
	a = b.add_unit("boxer", 0, c(0, 0), "armor")
	tank = b.add_unit("crab", 1, c(1, 0), "armor")
	go(b)
	b.do_attack(a, "base", tank.pos)
	expect(tank.hp == 4 and tank.back == 0 and a.hp == 3 and a.back != 0, "the second punch goes through; what comes back does not set off the other armour")

## A board where the first team is furious already; `kind` stands in the middle.
func angry(kind: String, module := "") -> Array:
	var b := board()
	b.game = 2; b.fury_full = 4
	var a := b.add_unit(kind, 0, c(0, 0), module)
	go(b)
	b.fury = [4, 0]
	return [b, a]

func bangs() -> void:
	var b := board()
	b.fury_full = 4
	var a := b.add_unit("lobster", 0, c(0, 0))
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	go(b)
	expect(not b.can_attack(a, "bang"), "nobody bangs before the crew has had enough")
	b.do_attack(a, "base", foe.pos)
	same(b.fury, [0, 2], "a lost life and a torn module make a crew angrier")
	b.swallow(foe)
	same(b.fury, [0, 4], "somebody in the abyss counts for two, and full is full")
	expect(b.log.any(func(e): return e.type == "fury" and e.full), "and it is told")
	b = board(); a = b.add_unit("lobster", 0, c(0, 0)); foe = b.add_unit("lobster", 1, c(1, 0)); go(b)
	b.do_attack(a, "base", foe.pos)
	expect(b.fury == [0, 0] and b.targets(foe, "bang").is_empty(), "the first games know nothing about it")
	# The crab runs along.
	var set := angry("crab"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); foe.braced = true
	b.lay(b.add_module("saw"), c(2, 0))
	b.at(c(4, 0)).pos = c(4, -1)
	expect(b.do_attack(a, "bang", foe.pos), "the plow starts")
	expect(foe.pos == c(4, 0) and foe.hp == 2, "bracing does not help against the plow, and the rim hurts: %s %d" % [foe.pos, foe.hp])
	expect(a.pos == c(3, 0) and a.claw != 0, "the crab follows and takes what lies there")
	expect(b.fury[0] == 0 and a.acted, "the anger is gone and the turn too")
	set = angry("crab"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); b.cells[c(3, 0)].t = "abyss"
	b.do_attack(a, "bang", foe.pos)
	expect(not foe.alive and a.alive and a.pos == c(2, 0), "it stops before the abyss")
	# The shrimp throws everybody around.
	set = angry("shrimp"); b = set[0]; a = set[1]
	var near := b.add_unit("lobster", 1, c(-1, 0))
	foe = b.add_unit("lobster", 1, c(-2, 0))
	var friend := b.add_unit("lobster", 0, c(0, 1))
	same(b.targets(a, "bang").size(), 2, "the wave sees only opponents")
	b.do_attack(a, "bang", near.pos)
	expect(foe.pos == c(-3, 0) and near.pos == c(-2, 0) and friend.pos == c(0, 1), "those farther away make room: %s %s" % [foe.pos, near.pos])
	# The lobster.
	set = angry("lobster"); b = set[0]; a = set[1]
	near = b.add_unit("lobster", 1, c(1, 0), "saw"); foe = b.add_unit("lobster", 1, c(-1, 0)); friend = b.add_unit("lobster", 0, c(0, 1))
	b.do_attack(a, "bang", near.pos)
	expect(near.hp == 4 and near.claw == 0 and foe.hp == 2 and friend.hp == 5, "the whirl hits every opponent beside")
	expect(near.pos == c(2, 0) and foe.pos == c(-2, 0), "and shoves them away")
	# The hermit.
	set = angry("hermit", "weight"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(3, -2), "saw")
	b.do_attack(a, "bang", foe.pos)
	expect(a.pos == c(3, -2) and foe.pos == c(0, 0), "the hermit changes places")
	expect(b.kind_of(a.claw) == "saw" and b.kind_of(a.back) == "" and b.kind_of(foe.back) == "weight" and foe.claw == 0, "and everything they wear")
	expect(not a.acted and a.steps == 3 and b.can_attack(a, "base") and not b.can_attack(a, "bang"), "and may go on, once")
	set = angry("hermit"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(2, 0)); foe.boss = true
	expect(foe.pos not in b.targets(a, "bang") and b.team(0)[0].pos in b.targets(a, "bang"), "not with a boss, but with a friend")
	# The boxer.
	set = angry("boxer"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(-1, 0)); foe.hp = 9
	b.do_attack(a, "bang", foe.pos)
	expect(foe.hp == 4 and foe.pos == c(-3, 0), "the uppercut takes four, and the crash one more")
	set = angry("boxer"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0), "armor")
	b.do_attack(a, "bang", foe.pos)
	expect(foe.hp >= 4 and foe.back == 0 and a.hp == 3, "the armour swallows even that")
	# The fiddler.
	for turn in 2:
		set = angry("fiddler"); b = set[0]; a = set[1]
		near = b.add_unit("lobster", 1, c(1, 0)); foe = b.add_unit("lobster", 1, c(0, 1)); friend = b.add_unit("lobster", 0, c(-1, 0))
		b.do_attack(a, "bang", near.pos, turn)
		expect(near.hp == 3 and foe.hp == 3 and a.acted, "the applause hurts everybody beside it")
		same([near.pos, foe.pos, friend.pos], [c(-1, 1), c(-1, 0), c(1, -1)] if turn == 1 else [c(0, -1), c(1, -1), c(0, 1)], "and they all go round without a crash")
		same(friend.hp, 5, "a friend is only turned")
	set = angry("fiddler"); b = set[0]; a = set[1]
	for d in 6:
		var one := b.add_unit("lobster", 1, Hex.neighbor(c(0, 0), d))
		one.hp = 9
	b.do_attack(a, "bang", c(1, 0), 1)
	expect(b.team(1).size() == 7, "six at once end well")
	# Three of them evenly around the fiddler all have room, one after the other.
	set = angry("fiddler"); b = set[0]; a = set[1]
	var ring := []
	for dir in [0, 2, 4]: ring.append(b.add_unit("lobster", 1, Hex.neighbor(c(0, 0), dir)))
	b.do_attack(a, "bang", ring[0].pos, 1)
	for i in 3: expect(ring[i].hp == 3 and ring[i].pos == Hex.neighbor(c(0, 0), i * 2 + 2), "one place on, without a crash: %s %d" % [ring[i].pos, ring[i].hp])
	# A friend who is slapped onto the exit has arrived.
	b = board(); b.exits = [Hex.neighbor(c(0, 0), 1)]
	a = b.add_unit("fiddler", 0, c(0, 0)); near = b.add_unit("lobster", 0, c(1, 0)); b.add_unit("lobster", 1, c(-3, 0))
	go(b)
	b.do_attack(a, "base", near.pos, 1)
	expect(b.winner == 0, "thrown to the exit counts: %s" % near.pos)

	# The crayfish.
	set = angry("crayfish"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); foe.braced = true
	b.do_attack(a, "bang", foe.pos)
	expect(foe.pos == c(-3, 0) and foe.hp == 2 and a.pos == c(0, 0), "towed over its back: %s" % foe.pos)
	set = angry("crayfish"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); b.cells[c(-1, 0)].t = "abyss"
	b.do_attack(a, "bang", foe.pos)
	expect(not foe.alive and a.alive, "straight into the abyss behind it")
	set = angry("crayfish"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); foe.hp = 9; near = b.add_unit("lobster", 1, c(-1, 0))
	b.do_attack(a, "bang", foe.pos)
	expect(foe.pos == c(1, 0) and foe.hp == 5 and near.hp == 4 and a.hp == 5, "with somebody behind it they crash and stay")
	set = angry("crayfish"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0), "weight"); foe.hp = 9
	b.do_attack(a, "bang", foe.pos)
	same(foe.pos, c(-1, 0), "a heavy one lands right behind")

	# The isopod.
	set = angry("isopod"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(2, 0)); foe.braced = true; near = b.add_unit("lobster", 1, c(-1, 0))
	var mate := b.add_unit("lobster", 0, c(0, 1)); var aside := b.add_unit("lobster", 1, c(1, 1))
	b.do_attack(a, "bang", foe.pos)
	expect(foe.pos == c(1, 0) and foe.hp == 3 and near.hp == 3, "everybody comes closer for a hug: %s" % foe.pos)
	expect(mate.hp == 5 and aside.hp == 5 and aside.pos == c(1, 1), "but no friend, and nobody out of line")
	set = angry("isopod"); b = set[0]; a = set[1]
	b.cells[c(1, 0)].t = "abyss"; b.cells[c(-1, 0)].t = "rock"
	foe = b.add_unit("lobster", 1, c(2, 0)); near = b.add_unit("lobster", 1, c(-2, 0))
	expect(c(-2, 0) not in b.targets(a, "bang"), "no hug through a rock")
	b.do_attack(a, "bang", foe.pos)
	expect(not foe.alive and near.hp == 5, "somebody falls on the way")
	set = angry("isopod"); b = set[0]; a = set[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); near = b.add_unit("lobster", 1, c(2, 0))
	b.do_attack(a, "bang", foe.pos)
	expect(foe.hp == 3 and near.hp == 5 and near.pos == c(2, 0), "whoever stands behind somebody is not reached")
	set = angry("isopod"); b = set[0]; a = set[1]
	b.add_unit("charger", 1, c(2, 0)); near = b.add_unit("charger", 1, c(0, 1))
	expect(b.targets(a, "bang") == ([near.pos] as Array[Vector2i]), "a charger is only hit from beside")

	# The spiny lobster: either of the two may be pointed at.
	for at in [1, 2]:
		set = angry("spiny"); b = set[0]; a = set[1]
		foe = b.add_unit("lobster", 1, c(1, 0)); foe.braced = true; near = b.add_unit("lobster", 1, c(2, 0)); aside = b.add_unit("lobster", 1, c(3, 0))
		expect(b.do_attack(a, "bang", c(at, 0)) and foe.hp == 2 and near.hp == 2 and aside.hp == 5, "both on one skewer, pointed at %d" % at)
	set = angry("spiny"); b = set[0]; a = set[1]
	mate = b.add_unit("lobster", 0, c(1, 0)); near = b.add_unit("lobster", 1, c(2, 0)); b.cells[c(-1, 0)].t = "rock"; b.add_unit("lobster", 1, c(-2, 0))
	expect(b.targets(a, "bang") == ([near.pos] as Array[Vector2i]), "neither a friend nor anybody behind a rock")
	b.do_attack(a, "bang", near.pos)
	expect(mate.hp == 5 and near.hp == 2, "it goes past a friend")

func vents() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(1, 0))
	var foe := b.add_unit("lobster", 1, c(-1, 0))
	b.cells[c(0, 0)].t = "rock"
	b.cells[c(0, 0)].vent = true
	go(b)
	a.acted = true
	b.end_turn()
	foe.acted = true
	b.end_turn()
	expect(a.pos == c(1, 0) and b.round_no == 2 and b.rumbling(), "a vent waits and bubbles in the second round")
	a.acted = true
	b.end_turn()
	expect(a.pos == c(1, 0), "until the round is over")
	b.end_turn()
	expect(a.pos == c(3, 0), "then it throws those around by two")
	expect(foe.pos == c(-1, 0) and b.tears == [0, 0], "but nobody who braced")

func anemones() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(0, 0))
	b.cells[c(1, 0)].anemone = true
	for cell in [c(1, -1), c(0, 1)]: b.cells[cell].t = "rock"
	go(b)
	expect(b.reachable(a).has(c(1, 0)) and not b.reachable(a).has(c(2, 0)), "an anemone ends every walk")
	b = board()
	a = b.add_unit("shrimp", 0, c(-1, 0))
	var foe := b.add_unit("lobster", 1, c(0, 0))
	b.cells[c(1, 0)].anemone = true
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(foe.pos == c(1, 0) and foe.stuck, "it catches whoever is thrown in")
	b.end_turn()
	expect(foe.steps == 0 and b.can_attack(foe, "base"), "they cannot walk in their next turn, only fight")
	b.end_turn(); b.end_turn()
	same(foe.steps, 3, "and then they are free")

## What an audit found: rules that were written down but did not hold in a corner.
func audited() -> void:
	# The last two boil at the same moment.
	var b := Battle.new()
	b.cells = LevelGen.plain()
	var a := b.add_unit("crab", 0, c(4, 0))
	var foe := b.add_unit("crab", 1, c(-4, 0))
	b.start()
	a.hp = 1; foe.hp = 1; b.boil = 2
	b.end_turn(); b.end_turn()
	expect(b.winner == Battle.DRAW and not a.alive and not foe.alive, "whoever boils together loses together")
	# Glued to an anemone nobody goes anywhere, not even with an attack.
	b = board()
	a = b.add_unit("hermit", 0, c(-3, 0)); foe = b.add_unit("lobster", 1, c(0, 0))
	go(b)
	expect(foe.pos in b.targets(a, "base"), "the hermit reaches three cells")
	a.stuck = true
	expect(foe.pos not in b.targets(a, "base"), "but not while it is stuck")
	foe.pos = c(-2, 0)
	expect(foe.pos in b.targets(a, "base"), "a neighbour is still in reach")
	var made := angry("crab")
	b = made[0]; a = made[1]
	foe = b.add_unit("lobster", 1, c(1, 0)); a.stuck = true
	b.do_attack(a, "bang", foe.pos)
	expect(a.pos == c(0, 0) and foe.pos != c(1, 0), "a stuck crab shoves but does not run after them")
	# Bracing does not help against a tantrum, whoever it is.
	made = angry("fiddler")
	b = made[0]; a = made[1]
	var mate: Borg = b.add_unit("lobster", 0, c(1, 0)); mate.braced = true
	foe = b.add_unit("lobster", 1, c(-1, 0))
	b.do_attack(a, "bang", foe.pos)
	expect(mate.pos != c(1, 0), "applause turns a braced friend as well")
	# Fury is for lives really lost.
	b = board()
	b.fury_full = 7
	a = b.add_unit("lobster", 0, c(0, 0), "saw"); foe = b.add_unit("shrimp", 1, c(1, 0))
	go(b)
	foe.hp = 1
	b.do_attack(a, "claw", foe.pos)
	same(b.fury[1], 1, "one life lost is one point of fury")
	# An anemone stops whoever walks in, also in two goes.
	b = board()
	a = b.add_unit("lobster", 0, c(0, 0), "saw")
	b.cells[c(1, 0)].anemone = true
	go(b)
	b.do_move(a, c(1, 0))
	expect(a.steps == 0 and not a.stuck and b.can_attack(a, "base"), "whoever walks into an anemone stays there for the turn")
	b.end_turn(); b.end_turn()
	same(a.steps, 3, "and leaves with the next one")
	# A battery that goes on at the start of the turn counts at once.
	b = board()
	a = b.add_unit("shrimp", 0, c(0, 0)); mate = b.add_unit("isopod", 0, c(-1, 0))
	a.belt.append(b.add_module("battery"))
	b.start(); b.end_turn(); b.end_turn()
	expect(a.back != 0 and mate.steps == 3 and a.steps == 4, "a battery out of the pocket gives its step at once")
	# Nobody pulls the manager, so a hug from two cells away would be for nothing.
	made = angry("isopod")
	b = made[0]; a = made[1]
	foe = b.add_unit("lobster", 1, c(2, 0)); foe.boss = true
	expect(foe.pos not in b.targets(a, "bang"), "the manager is not hugged from afar")
	# The current drowns one and the last other one boils: nobody is left, so nobody wins.
	b = Battle.new()
	b.cells = LevelGen.plain(); b.game = 0      # nobody braces
	a = b.add_unit("crab", 0, c(1, 0)); foe = b.add_unit("crab", 1, c(-4, 0))
	b.cells[c(1, 0)].flow = 0; b.cells[Hex.neighbor(c(1, 0), 0)].t = "abyss"
	b.start()
	foe.hp = 1; b.boil = 3
	b.end_turn(); b.end_turn()
	expect(b.winner == Battle.DRAW and not a.alive and not foe.alive, "the sea takes everybody at once")
	# However somebody gets into an anemone, it stops them.
	b = board()
	a = b.add_unit("crayfish", 0, c(0, 0), "propeller"); foe = b.add_unit("lobster", 1, c(1, 0))
	b.cells[c(-1, 0)].anemone = true
	go(b)
	b.do_attack(a, "base", foe.pos)
	expect(a.pos == c(-1, 0) and a.steps == 0, "hopping back into an anemone costs the steps, propeller or not")
	made = angry("hermit")
	b = made[0]; a = made[1]
	foe = b.add_unit("lobster", 1, c(2, 0))
	expect(foe.pos in b.targets(a, "bang"), "the hermit moves in with anybody near")
	a.stuck = true
	expect(b.targets(a, "bang").is_empty(), "but not out of an anemone")
	# Everything but the loudspeaker is there and everybody is alone: a crate still brings something.
	b = Battle.new()
	b.cells = LevelGen.plain(); b.game = 2
	for who in 2: b.add_unit("crab", who, c(4 - who * 8, 0))
	for kind in Defs.MODULES: if kind != "speaker": b.units[0].belt.append(b.add_module(kind))
	for i in 60: expect(b.next_drop() not in ["", "speaker"], "a crate always has something in it")
	# What is built on one side is built on the other, so the way out has to be free on both.
	for level_seed in range(1, 121):
		b = LevelGen.make(Campaign.new().trial("stamp", level_seed))
		expect(b.exits.size() == 2 and b.exits.all(func(e): return b.ground(e) == "sand"), "both ways out of mission %d are open" % level_seed)

## Two holes, one way through.
func holes() -> void:
	var here := c(-2, 0)
	var there := c(2, 0)
	var fresh := func() -> Battle:
		var b := board()
		for cell in [here, there]: b.cells[cell].hole = true
		return b
	var b: Battle = fresh.call()
	var a := b.add_unit("crab", 0, c(-3, 0))
	b.add_unit("crab", 1, c(0, -4))
	b.start()
	expect(b.way_out(here) == there and b.way_out(there) == here, "the holes lead to each other")
	var ways := b.reachable(a)
	expect(ways.has(here) and ways.get(c(-1, 0), []).all(func(cell): return cell != here), "nobody walks over a hole")
	expect(b.do_move(a, here) and a.pos == there and a.steps == Defs.FIRST_STEPS - 1, "in here, out there, for a single step")
	expect(b.do_move(a, c(3, 0)) and a.pos == c(3, 0), "and on with what is left")
	b = fresh.call()
	a = b.add_unit("crab", 0, c(-3, 0))
	var other := b.add_unit("crab", 1, there)
	b.start()
	expect(b.do_move(a, here) and a.pos == here and other.pos == there, "when somebody stands there, the way is shut")
	b = fresh.call()
	a = b.add_unit("shrimp", 0, c(-4, 0))
	other = b.add_unit("crab", 1, c(-3, 0))
	b.start()
	b.push(other, 0, 3)
	expect(other.pos == there and other.hp == other.max_hp, "whoever is thrown in comes out there and flies no farther")
	b = fresh.call()
	a = b.add_unit("crab", 0, c(-4, 0))
	other = b.add_unit("crab", 1, c(-3, 0))
	other.bubbled = true
	b.start()
	b.push(other, 0, 1)
	expect(other.pos == there and not other.bubbled, "not even in a bubble")
	b = fresh.call()
	b.cells[c(-3, 0)].flow = 0
	other = b.add_unit("crab", 1, c(-3, 0))
	b.add_unit("crab", 0, c(0, 4))
	b.start()
	b.flow()
	expect(other.pos == there, "the current takes them through as well")
	expect(not b.free_floor(here), "nothing is ever put into a hole")
	b = fresh.call()
	other = b.add_unit("crab", 1, c(-3, 0))
	b.add_unit("crab", 0, c(0, 4))
	b.start()
	var walk: Dictionary = b.threat(other).walk
	expect(walk.has(there) and not walk.has(here), "nobody stops in a hole that leads on")
	b.add_unit("crab", 0, there)
	walk = b.threat(other).walk
	expect(walk.has(here) and not walk.has(there), "but they do in one that is shut")
	for who in [2, 3, 4]:
		var crews := range(who).map(func(_w): return [{"kind": "crab", "module": "saw"}])
		b = LevelGen.make({"seed": 11 + who, "game": 2, "mode": "last" if who > 2 else "duel", "crews": crews, "biome": "mud"})
		var all := b.cells.keys().filter(func(cell): return b.has(cell, "hole"))
		expect(all.size() == (3 if who == 3 else 2) and all.all(func(cell): return b.way_out(cell) in all and b.way_out(cell) != cell), "%d players have connected holes" % who)

## What is drawn as the reach of a rival is what it can really hit: somebody put there is among its targets, and nowhere else.
func threats() -> void:
	seed(5)
	var checked := 0
	for round in 40:
		var biome: String = Defs.BIOMES.keys()[round % Defs.BIOMES.size()]
		var b := LevelGen.make({"seed": 900 + round, "game": 2, "mode": "match", "biome": biome, "first": 0, "crews": [LevelGen.usual(Defs.TEAM), LevelGen.usual(Defs.TEAM)]})
		var rival: Borg = b.team(1)[round % 3]
		rival.kind = (Defs.BORGS.keys() + ["scampi"])[round % (Defs.BORGS.size() + 1)]
		var claws := Defs.MODULES.keys().filter(func(m): return Defs.MODULES[m].slot == "claw")
		b.modules[500] = claws[round % claws.size()]
		rival.claw = 500
		b.fury_full = Defs.FURY
		b.fury[1] = b.fury_full if round % 2 else 0
		var before := var_to_str(b.clone().take_log()) + str(b.units.map(func(u): return [u.pos, u.steps, u.hp]))
		var got := b.threat(rival)
		if before != var_to_str(b.clone().take_log()) + str(b.units.map(func(u): return [u.pos, u.steps, u.hp])): expect(false, "looking changes nothing")
		var then := b.clone()
		then.side = 1
		then.start_turn()
		var unit := then.by_id(rival.id)
		var start := unit.pos
		var real := {}
		var dummy := then.add_unit("crab", 0, Vector2i(99, 99))
		for one in then.units: if one.team == 0 and not one.is_charger(): one.back = 501      # something for the magnet
		then.modules[501] = "battery"
		var fits_in := func(cell): return then.ground(cell) != "rock" and (b.at(cell) == null or (b.at(cell).team == 0 and not b.at(cell).is_charger()))
		for from in [start] + got.walk.keys():
			unit.pos = from
			for cell in then.cells:
				if then.at(cell) != null and then.at(cell) != dummy:
					dummy.pos = Vector2i(99, 99)
				elif then.ground(cell) == "rock": continue
				else: dummy.pos = cell
				for weapon in ["base", "claw", "bang"]:
					if then.attack_of(unit, weapon) != "trade" and cell in then.targets(unit, weapon) and then.at(cell).team == 0: real[cell] = true
		var shown: Array = got.hit.keys().filter(fits_in)
		var missing := real.keys().filter(func(cell): return fits_in.call(cell) and cell not in shown)
		var extra := shown.filter(func(cell): return not real.has(cell))
		if not missing.is_empty() or not extra.is_empty(): expect(false, "reach of %s with %s on %s: missing %s, too much %s" % [rival.kind, b.kind_of(rival.claw), biome, missing, extra])
		checked += 1
	expect(checked == 40, "the reach of a rival is what it can hit")

func biomes() -> void:
	for biome in Defs.BIOMES:
		for game_seed in 60:
			var b := LevelGen.match_for_two(game_seed, 2, 0, [], biome)
			var fair := LevelGen.connected(b.cells)
			var n := {"vent": 0, "anemone": 0, "hole": 0}
			for cell in b.cells:
				for what in n:
					n[what] += int(b.has(cell, what))
					fair = fair and b.has(cell, what) == b.has(-cell, what)
				fair = fair and b.cells[cell].t == b.cells[-cell].t
			for cell in b.loose: fair = fair and b.kind_of(b.loose[cell]) == b.kind_of(b.loose.get(-cell, 0))
			expect(fair and n.vent == Defs.BIOMES[biome].vent * 2 and n.anemone == Defs.BIOMES[biome].anemone * 2 and n.hole == 2 * int(Defs.BIOMES[biome].get("hole", false)), "%s %d is symmetric and has its landmarks" % [biome, game_seed])

func batteries() -> void:
	var b := board()
	var a := b.add_unit("shrimp", 0, c(0, 0), "battery")
	var mate := b.add_unit("lobster", 0, c(-1, 0))
	b.start()
	expect(a.steps == 3 and mate.steps == 3, "a battery gives the whole team a step")
	b.end_turn(); b.end_turn()
	same(mate.steps, 4, "every turn")
	a.back = 0
	b.end_turn(); b.end_turn()
	same(mate.steps, 3, "until somebody tears it off")

func endings() -> void:
	var b := board()
	var a := b.add_unit("lobster", 0, c(3, 0), "saw")
	go(b)
	b.do_attack(a, "claw", c(4, 0))
	same(b.winner, -1, "one charger is not enough")
	a.acted = false; a.used.clear(); a.steps = 9
	b.at(c(4, -4)).hp = 1
	a.pos = c(3, -3)
	b.do_attack(a, "claw", c(4, -4))
	same(b.winner, 0, "both chargers win the match")
	b = board()
	a = b.add_unit("lobster", 0, c(0, -3), "saw")
	go(b)
	var last := b.at(c(0, -4))
	last.hp = 1
	b.do_attack(a, "base", last.pos)
	same(b.winner, 0, "so does knocking everybody out")
	b = board()
	b.start()
	b.at(c(4, 0)).hp = 1
	for i in 40: b.end_turn()
	expect(b.winner == 0 and b.round_no == 12, "after twelve rounds the lives decide")

func boards() -> void:
	for game_seed in 200:
		var b := LevelGen.match_for_two(game_seed)
		var fair := b.cells.size() == 61 and LevelGen.connected(b.cells)
		for cell in b.cells:
			var twin: Dictionary = b.cells[-cell]
			fair = fair and twin.t == b.cells[cell].t and (b.cells[cell].flow < 0 or twin.flow == (b.cells[cell].flow + 3) % 6)
		var spears := b.loose.keys()
		expect(fair and spears.size() == 2 and spears[0] == -spears[1], "board %d is symmetric and connected" % game_seed)
		expect(b.units.size() == 10 and b.chargers(0).size() == 2, "board %d has everybody" % game_seed)

## Everything that must hold whatever happens.
func sane(b: Battle) -> bool:
	var seen := {}
	for unit in b.units:
		for module in [unit.claw, unit.back]:
			if module != 0:
				if seen.has(module) or not unit.alive: return false
				seen[module] = true
		if unit.alive and (b.ground(unit.pos) != "sand" or b.units.any(func(u): return u != unit and u.alive and u.pos == unit.pos)): return false
	for cell in b.loose:
		if seen.has(b.loose[cell]) or b.ground(cell) != "sand": return false
		seen[b.loose[cell]] = true
	return true

func matches() -> void:
	var games := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 24
	var sum := {"first": 0.0, "rounds": 0, "torn": 0, "snapped": 0, "crates": 0, "falls": 0, "limit": 0, "draws": 0}
	var from := int(OS.get_environment("FROM"))
	for number in range(from, from + games):
		var rng := RandomNumberGenerator.new()
		rng.seed = number
		# Every other match uses everything there is.
		var full := number % 2 == 1
		var crews := [LevelGen.random_crew(rng), LevelGen.random_crew(rng)] if full else []
		var b := LevelGen.match_for_two(1000 + number, 2 if full else (1 if number % 4 else 0), (number / 2) % 2, crews, Defs.BIOMES.keys()[(number / 2) % Defs.BIOMES.size()] if full else "reef")
		var acts := 0
		while b.winner < 0 and acts < 600:
			var plan := Brain.think(b, rng, 1.5)
			var trial := b.clone()
			Brain.obey(trial, plan)
			var before := b.checksum()
			expect(before != trial.checksum(), "a preview leaves the real match alone")
			if not Brain.obey(b, plan): expect(false, "the bot made a legal move"); break
			if trial.checksum() != b.checksum() or trial.log != b.log: expect(false, "preview differs from what happened: %s" % plan)
			if not sane(b): expect(false, "modules or units went astray: %s" % plan)
			for event in b.take_log():
				match event.type:
					"tear": sum.torn += 1
					"snap", "swap": sum.snapped += 1
					"crate": sum.crates += 1
					"fall": sum.falls += 1
			acts += 1
		expect(b.winner >= 0, "match %d ends" % number)
		sum.first += 0.5 if b.winner == Battle.DRAW else (1.0 if b.winner == b.first else 0.0)
		sum.rounds += b.round_no
		sum.draws += int(b.winner == Battle.DRAW)
		sum.limit += int(b.round_no == Defs.ROUNDS)
	print("%d matches of bots: starting side wins %d %%, %.1f rounds, per match %.1f torn, %.1f snapped on, %.1f crates, %.1f falls; %d at the limit, %d draws" % [games,
		sum.first / games * 100, float(sum.rounds) / games, float(sum.torn) / games, float(sum.snapped) / games, float(sum.crates) / games, float(sum.falls) / games, sum.limit, sum.draws])
