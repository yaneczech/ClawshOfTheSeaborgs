extends SceneTree
## The two-slot campaign reward, without the campaign's special defeat condition.
var bad := 0
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var giant := {"kind": "giant", "module": "saw", "spares": ["armor"]}
	var pal := {"kind": "crab", "module": "battery"}
	var crew := [giant, pal]
	expect(Defs.crew_cost(crew) == 3 and Link.fair_crew(crew, "match") and Link.fair_crew(crew, "score") and Link.fair_crew(crew, "hill"), "a giant and one ordinary creature fill three slots")
	expect(not Link.fair_crew([giant], "duel") and not Link.fair_crew([giant], "last") and not Link.fair_crew([giant], "match"), "giant does not fit in one slot or an incomplete team")
	expect(not Link.fair_crew([giant, pal, {"kind": "shrimp", "module": "weight"}], "match"), "no fourth slot")
	expect(not Link.fair_crew([giant, giant], "match"), "no second giant")
	for wrong in [{"kind": "giant", "module": "armor", "spares": ["saw"]}, {"kind": "giant", "module": "saw"}, {"kind": "giant", "module": "saw", "spares": ["armor"], "hp": 99}]:
		expect(not Link.fair_crew([wrong, pal], "match"), "invalid giant equipment or stat override is rejected")
	var rng := RandomNumberGenerator.new()
	for i in 30:
		expect(LevelGen.random_crew(rng).all(func(one): return one.kind != "giant"), "the locked giant is outside the random pool")
	var ordinary := LevelGen.usual(Defs.TEAM)
	var b := LevelGen.make({"seed": 42, "mode": "match", "game": 2, "biome": "reef", "crews": [crew, ordinary]})
	var unit: Borg = b.team(0)[0]
	expect(unit.kind == "giant" and unit.look() == "giant" and unit.huge() and not unit.boss and unit.hp == Defs.GIANT.hp and unit.strikes == 2, "the reward has its own body, stats and two attacks")
	expect(b.wears(unit, "saw") and b.wears(unit, "armor") and b.boss_of(0) == null, "two worn modules and no campaign boss condition")
	expect(b.can_attack(unit, "base") and b.can_attack(unit, "claw"), "two different attacks are initially available")
	unit.used.append("base")
	expect(not b.can_attack(unit, "base") and b.can_attack(unit, "claw"), "same attack cannot be repeated")
	var copy := Battle.unpack(b.pack())
	expect(copy != null and copy.by_id(unit.id).kind == "giant" and copy.by_id(unit.id).strikes == 2 and copy.checksum() == b.checksum(), "saving and synchronizing preserve the recruited giant")
	b.knock_out(unit, 0)
	expect(b.winner < 0 and b.team(0).size() == 1, "losing the recruited giant alone does not lose the match")
	b = Battle.new()
	b.cells = LevelGen.plain()
	var ours := b.add_unit("crab", 0, Vector2i(-3, 0))
	unit = b.add_unit("giant", 1, Vector2i.ZERO, "saw")
	var other := b.add_unit("shrimp", 1, Vector2i(3, -1))
	b.push(unit, 0, 3)
	expect(Hex.distance(Vector2i.ZERO, unit.pos) == 1, "natural weight limits a push without equipment")
	var at := unit.pos
	b.pull(unit, 3, 3)
	expect(Hex.distance(at, unit.pos) == 1, "natural weight limits a pull")
	b.goal = "score"
	b.target = 7
	b.dress(unit, giant)
	b.tear_off(unit, "claw", 0)
	expect(b.score[0] == 2 and unit.bounty_claimed, "the giant's first torn module earns two points")
	var saved := Battle.unpack(b.pack())
	expect(saved != null and saved.by_id(unit.id).bounty_claimed, "the one-time bonus survives saving")
	b.attract(ours, unit, unit.pos)
	expect(b.score[0] == 3, "later modules earn the ordinary point")
	b.score[0] = 0
	b.knock_out(unit, 0)
	expect(b.score[0] == Defs.knockout_points("giant") and b.winner < 0 and other.alive and ours.alive, "giant knockout awards its bounty")
	b = Battle.new()
	b.cells = LevelGen.plain()
	b.goal = "hill"
	b.target = 4
	b.hill.assign([Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)])
	b.add_unit("giant", 0, Vector2i.ZERO)
	b.add_unit("crab", 1, Vector2i(1, 0))
	b.count_hill()
	expect(b.score[0] == 1 and b.score[1] == 0, "the giant counts as two on the hill")
	b.add_unit("shrimp", 1, Vector2i(0, 1))
	b.count_hill()
	expect(b.score[0] == 1 and b.score[1] == 0, "two ordinary occupants contest the giant")
	var campaign := Campaign.new()
	campaign.reach("boss", 1)
	b = LevelGen.make(campaign.setup("boss", 1))
	unit = b.boss_of(1)
	# His secretaries leave him alone when blowing at him does nothing.
	var fair := true
	for number in 8:
		var fight := LevelGen.make(campaign.setup("boss", 900 + number))
		rng.seed = number
		for i in 70:
			if fight.winner >= 0: break
			var plan := Brain.decide(fight, rng, 1)
			if fight.side == 1 and plan.t == "attack" and plan.at == fight.boss_of(1).pos and fight.by_id(plan.id) != fight.boss_of(1):
				var trial := fight.clone()
				Brain.obey(trial, plan)
				if Brain.value(trial, 1) <= Brain.value(fight, 1) + 0.001: fair = false
			Brain.obey(fight, plan)
			fight.log.clear()
	expect(fair, "nobody strikes at the manager on their own side for nothing")
	var before := unit.pos
	b.push(unit, 0, 3)
	expect(unit.pos == before and unit.hp == 10 and unit.boss, "campaign Kanimiso retains original immunity and stats")
	b.knock_out(unit, 0)
	expect(b.winner == 0, "defeating the campaign boss still wins the mission immediately")
	print("BOSS ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
