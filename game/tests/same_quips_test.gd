extends SceneTree
## Two computers at one table say the same jokes, whatever the language, the settings and what is on the screen.
var failures := 0
func _initialize() -> void: call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: failures += 1

func table(battle: Battle, link: Link) -> BattleView:
	var view := BattleView.new()
	view.battle = battle
	view.link = link
	view.origin = 4711
	view.hud = BattleHud.new()
	return view

func discard(view: BattleView) -> void:
	view.hud.stand_in.free()
	view.hud.free()
	view.terrain.lines.free()
	for node in [view.terrain, view.fx, view.toys, view.crowd]: node.free()
	view.free()

## Everything one computer decides to say in a long made-up match: [who, when, which line].
func listen(view: BattleView, tongue: String, from := 0, to := 400) -> Array:
	Words.talk(tongue)
	var said := []
	for i in range(from, to):
		view.battle.round_no = 1 + i / 8
		view.moment = i * 7919
		view.beat = -1
		var type: String = ["turn", "tear", "snap", "bump", "out", "held", "stuck"][i % 7]
		var events: Array[Dictionary] = [{"type": type, "id": 1 + i % 4, "side": i % 2, "slot": "claw", "module": 1, "kind": ""}]
		var chat := view.chatter(events)
		view.spoken = not chat.is_empty()
		view.beat = 0
		var word: String = view.pick(Words.SHOUTS.tear, "shout tear")
		said.append([chat.get("id", -1), chat.get("index", -1), chat.get("rare", ""), Words.SHOUTS.tear.find(word), view.fans_free(), chat.get("line", "")])
	return said

func plain(said: Array) -> Array: return said.map(func(one): return one.slice(0, 5))

func run() -> void:
	var battle := Battle.new()
	battle.teams = 2
	var kinds := ["lobster", "shrimp", "hermit", "boxer"]
	for i in 4:
		var unit := Borg.new()
		unit.id = i + 1; unit.kind = kinds[i]; unit.team = i % 2; unit.hp = 5; unit.pos = Vector2i(i, 0)
		battle.units.append(unit)
	var link := Link.new()
	var one := table(battle, link)
	var two := table(battle, link)
	two.comics = false
	two.hud.quiet = 99.0
	two.hud.said_time = 4.0
	var first := listen(one, "cs")
	expect(first == listen(two, "cs"), "the same words, even with the bubbles off here and the computer talking")
	expect(first.any(func(s): return s[2] != "") and first.any(func(s): return s[2] == "" and s[0] > 0) and first.any(func(s): return s[0] < 0) and first.any(func(s): return s[4]), "rare ones, common ones, silence and the crowd all happen")
	var rare := first.map(func(s): return s[2]).filter(func(key): return key != "")
	expect(rare.all(func(key): return rare.count(key) == 1), "no rare one twice")
	var three := table(battle, link)
	var english := listen(three, "en")
	expect(plain(first) == plain(english), "the same speakers and the same jokes in another language")
	var twins := true
	for i in first.size():
		if first[i][5] == "" or first[i][2] != "" or i % 7 == 0: continue      # greetings differ between languages
		var where: Dictionary = WordsCs.QUIPS[["turn", "tear", "snap", "bump", "out", "held", "stuck"][i % 7]]
		var there: Dictionary = WordsEn.QUIPS[["turn", "tear", "snap", "bump", "out", "held", "stuck"][i % 7]]
		if not where.keys().any(func(part): return where[part].has(first[i][5]) and there[part][where[part].find(first[i][5])] == english[i][5]): twins = false
	expect(twins, "and each line is the translation of the other")
	# Somebody drops out and comes back in the middle.
	var host := table(battle, link)
	listen(host, "cs", 0, 200)
	var back := table(battle, link)
	back.recall(bytes_to_var(var_to_bytes(host.told())))
	expect(listen(host, "cs", 200) == listen(back, "cs", 200), "whoever comes back hears what the others hear")
	var before := back.told()
	for wrong in [null, 3, {}, {"lan": 1, "rare": [], "next": 0, "fans": 0}, {"lan": true, "rare": [], "next": "x", "fans": 0}]: back.recall(wrong)
	expect(back.told() == before, "nonsense from the network changes nothing")
	var other := table(battle, link)
	other.origin = 12
	expect(listen(other, "cs") != first, "another match has other jokes")
	for view in [one, two, three, host, back, other]: discard(view)
	link.free()
	print("SAME QUIPS ", "PASS" if failures == 0 else "FAILED")
	quit(mini(failures, 1))
