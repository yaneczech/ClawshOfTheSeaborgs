class_name DuelScreen
extends SeaPage
## Result of a match.

signal done
signal again
var battle: Battle
var once := Chip.new(Words.RESULT.again, Vector2.ZERO, Vector2(300, 84), "solid")
var menu := Chip.new(Words.RESULT.menu, Vector2.ZERO, Vector2(80, 84), "link")

func _ready() -> void:
	once.font_size = 40
	once.hot = true
	once.pressed.connect(func(): again.emit())
	menu.pressed.connect(func(): done.emit())
	add_child(once)
	add_child(menu)

func _process(delta: float) -> void:
	super(delta)
	once.position = Vector2(Ui.EDGE, size.y - 212)
	menu.position = Vector2(Ui.EDGE + 344, size.y - 212)

func _draw() -> void:
	sea()
	page(Rect2(72, 72, size.x - 144, size.y - 144))
	var who := battle.winner
	Ui.text(self, Vector2(Ui.EDGE - 6, 280), Words.RESULT.draw if who == 2 else Words.RESULT.won % Words.SIDES[who], 168, Ui.SIDES[who] if who < 2 else Ui.PAPER, "title")
	var line: String = Words.RESULT.even
	if who < 2:
		line = Words.RESULT.limit
		if battle.team(1 - who).is_empty(): line = Words.RESULT.team
		elif battle.chargers(1 - who).is_empty(): line = Words.RESULT.chargers
	Ui.text(self, Vector2(Ui.EDGE, 356), line, 30, Ui.QUIET)
	var values := [[Words.RESULT.torn, "%d : %d" % battle.tears], [Words.RESULT.rounds, battle.round_no], [Words.RESULT.chain, battle.best_chain]]
	for index in 3:
		var x: float = Ui.EDGE + [0, 300, 440][index]
		Ui.text(self, Vector2(x - 3, 620), str(values[index][1]), 110, Ui.PAPER, "title")
		Ui.text(self, Vector2(x, 666), values[index][0], 25, Ui.QUIET)
	var shown := who if who < 2 else 0
	for index in 3:
		var team := shown if who < 2 else index % 2
		var crew := battle.units.filter(func(u): return u.team == team and not u.is_charger())
		specimen(crew[index].kind, Vector2(size.x - Ui.EDGE - 140 - (2 - index) * 285, 600), 150, team)
