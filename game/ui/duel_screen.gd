class_name DuelScreen
extends SeaPage
## Result of a match or of a mission.

signal done
signal again
var battle: Battle
var waits := false           # a guest: only the host may call a rematch
var recruit_unlocked := false
var mission := false         # the first player is the hero of the campaign
var once := SeaPage.main_chip(Words.RESULT.again)
var menu := Chip.new(Words.RESULT.menu, Vector2.ZERO, Vector2(120, 64), "link")

func _ready() -> void:
	main = once
	out = menu
	if mission:
		once.caption = Words.RESULT.go if battle.winner == 0 else Words.RESULT.retry
		menu.caption = Words.RESULT.map
		menu.visible = battle.winner != 0
	if waits:
		once.disabled = true
		once.font_size = 34
		once.caption = Words.NET.again
	once.pressed.connect(func(): again.emit())
	menu.pressed.connect(func(): done.emit())
	add_child(once)
	add_child(menu)

func _process(delta: float) -> void:
	super(delta)
	foot([menu])

func reason(who: int) -> String:
	if who == Battle.DRAW: return Words.RESULT.even
	if battle.goal in ["score", "hill"] and battle.score[who] >= battle.target: return Words.RESULT[battle.goal]
	if battle.teams > 2: return Words.RESULT.last
	if battle.team(1 - who).is_empty(): return Words.RESULT.team
	if battle.units.any(func(u): return u.team == 1 - who and u.is_charger()) and battle.chargers(1 - who).is_empty(): return Words.RESULT.chargers
	return Words.RESULT.limit

func _draw() -> void:
	sea()
	var area := frame()
	var who := battle.winner
	var drawn := who == Battle.DRAW
	var title: String = Words.RESULT.draw if drawn else Words.RESULT.won % Words.SIDES[Ui.flags[who]]
	var line := reason(who)
	var tone: Color = Ui.PAPER if drawn else Ui.SIDES[who]
	if mission:
		title = Words.RESULT.mission_won if who == 0 else Words.RESULT.mission_lost
		tone = Ui.GOLD if who == 0 else Ui.RED
		if battle.goal in ["reach", "survive", "boss"] or who != 0: line = Story.RESULT[battle.goal if who == 0 else "lost"]
	Ui.neon(self, Vector2(area.position.x - 6, 224), title, Chip.fit(title, 168, area.size.x - 200, "title"), Ui.PAPER, tone)
	if not drawn: Ui.icon(self, Ui.MARKS[who], Vector2(area.end.x - 76, 164), 68, Ui.SIDES[who])
	Ui.text(self, Vector2(area.position.x, 292), line, 32, Ui.MUTED)
	if recruit_unlocked: Ui.text(self, Vector2(area.position.x, 328), Words.CREW.giant_unlocked, Chip.fit(Words.CREW.giant_unlocked, 28, area.size.x, "head"), Ui.GOLD, "head")
	var panel := Rect2(area.position.x, 344, area.size.x, minf(520.0, area.end.y - 344))
	page(panel)
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 6)), tone)
	# Numbers on the left, whoever is still standing on the right.
	var crowd := battle.units.filter(func(u): return not u.is_charger() and u.alive and (drawn or u.team == who)).slice(0, 5)
	var side := minf(280.0, (panel.size.x * 0.56) / maxi(1, crowd.size()) - 16)
	for index in crowd.size(): specimen(crowd[index].look(), Vector2(panel.end.x - 48 - side * 0.5 - (crowd.size() - 1 - index) * (side + 16), panel.get_center().y), side, crowd[index].team)
	# What decided comes first, then the rest.
	var lost := func(charged: bool) -> Array: return [1, 0].map(func(t): return battle.units.filter(func(u): return u.team == t and u.is_charger() == charged and not u.alive).size())
	var rows := [[Words.RESULT.torn, battle.tears], [Words.count(battle.round_no, Words.RESULT.rounds), [battle.round_no]], [Words.RESULT.chain, [battle.best_chain]]]
	if battle.goal in ["score", "hill"]: rows.push_front([Words.RESULT.points, battle.score])
	elif battle.teams == 2:
		var blown: Array = lost.call(true)
		if who >= 0 and who < 2 and blown[who] > 1 and not battle.team(1 - who).is_empty(): rows.push_front([Words.RESULT.blown, blown])
		else: rows.push_front([Words.RESULT.out, lost.call(false)])
	rows = rows.slice(0, 4)
	var tall := panel.size.y / rows.size()
	var wide := panel.size.x * 0.40 - 48.0
	for index in rows.size():
		var y := roundf(panel.position.y + index * tall)
		if index > 0: Ui.rule(self, Vector2(panel.position.x + 48, y), wide - 48)
		Ui.text(self, Vector2(panel.position.x + 48, y + tall * 0.5 + 11), rows[index][0], 34 if index == 0 else 28, Ui.PAPER if index == 0 else Ui.QUIET)
		# Each side counts in its own colour.
		var x := panel.position.x + wide
		var list: Array = rows[index][1]
		var big := 84 if index == 0 else 64
		for k in range(list.size() - 1, -1, -1):
			x -= Ui.wide(str(list[k]), big, "title")
			if list.size() > 1:
				Ui.icon(self, Ui.MARKS[k], Vector2(x - 22, y + tall * 0.5), 13, Ui.SIDES[k])
			Ui.text(self, Vector2(x, y + tall * 0.5 + big * 0.36), str(list[k]), big, Ui.SIDES[k] if list.size() > 1 else Ui.PAPER, "title")
			if k == 0: break
			x -= 80 if battle.teams < 3 else 56
			if battle.teams < 3: Ui.text(self, Vector2(x, y + tall * 0.5 + 16), ":", 48, Ui.QUIET, "title", HORIZONTAL_ALIGNMENT_CENTER, 40)
