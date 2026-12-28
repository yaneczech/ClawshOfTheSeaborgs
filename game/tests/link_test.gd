extends SceneTree
## Friends over the network without pictures: who gets in, what is passed on, and what is thrown away.
## Godot --headless --path . -s res://game/tests/link_test.gd
var bad := 0
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func rest(seconds: float) -> void: await create_timer(seconds).timeout
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	Link.PORT = 24000 + OS.get_process_id() % 700
	call_deferred("run")
func fresh() -> Link:
	var one := Link.new()
	root.add_child(one)
	return one
func run() -> void:
	var host := fresh()
	expect(host.host(Link.PORT), "a host opens")
	var twin := fresh()
	expect(not twin.host(Link.PORT), "the same port cannot be opened twice")
	var here := "127.0.0.1:%d" % Link.PORT
	expect(not twin.join("hello") and not twin.join("1.2.3") and not twin.join("127.0.0.1:99999"), "nonsense is not an address")
	var guests := []
	for i in 4:
		var one := fresh()
		guests.append(one)
		one.set_meta("why", "")
		one.ended.connect(func(why): one.set_meta("why", why))
		one.join(here)
		await rest(0.15)
	expect(host.count == 3 and guests.slice(0, 3).map(func(g): return g.me) == [1, 2, 3], "three friends get in")
	expect(guests[3].get_meta("why") == "full", "the fourth hears that it is full")
	expect(guests[0].count == 3, "everybody knows how many there are")
	var heard := []
	host.news.connect(func(from, m): heard.append([from, m]))
	guests[1].tell({"t": "crew", "crew": [1]})
	guests[0].tell({"t": "do", "command": {"t": "end"}, "sum": 5})
	await rest(0.2)
	expect(heard == [[2, {"t": "crew", "crew": [1]}]], "the host knows who said what")
	expect(host.inbox.size() == 1 and host.inbox[0].from == 1, "a move reaches the host")
	expect(guests[0].inbox.is_empty() and guests[1].inbox.size() == 1 and guests[2].inbox.size() == 1, "and the others, but not the one who made it")
	guests[2].close()
	await rest(0.2)
	expect(host.count == 2 and guests[0].count == 2, "one leaves and the others know")
	host.open = false
	var late := fresh(); late.set_meta("why", ""); late.ended.connect(func(why): late.set_meta("why", why)); late.join(here)
	await rest(0.3)
	expect(late.get_meta("why") == "busy", "nobody comes in the middle of a match")
	# Somebody whose line went dead without the host knowing, and somebody with a made-up ticket.
	var backs := []
	host.returned.connect(func(who): backs.append(who))
	var again := fresh(); again.ticket = guests[1].ticket; again.join(here)
	var thief := fresh(); thief.ticket = "0123456789abcdef"; thief.set_meta("why", ""); thief.ended.connect(func(why): thief.set_meta("why", why)); thief.join(here)
	await rest(0.4)
	expect(guests[1].ticket.length() == 32 and guests[1].ticket != guests[0].ticket, "everybody has a ticket of their own")
	expect(again.me == 2 and backs == [2] and host.count == 2 and guests[1].get_meta("why") == "lost", "with it they get their seat back and the old line is cut")
	expect(thief.get_meta("why") == "busy", "a made-up ticket opens nothing")
	var gone := []
	host.left.connect(func(who, meant): gone.append([who, meant]))
	again.part()
	await rest(0.3)
	expect(gone == [[2, true]] and host.count == 1, "a goodbye is not an accident")
	guests[1] = fresh(); guests[1].set_meta("why", ""); guests[1].ended.connect(func(why): guests[1].set_meta("why", why)); guests[1].ticket = again.ticket; guests[1].join(here)
	await rest(0.3)
	expect(backs == [2, 2] and host.count == 2, "and they may still come back")
	host.open = true
	# Somebody who does not speak our language.
	for bytes in ["GET / HTTP/1.1\r\n\r\n".to_ascii_buffer(), PackedByteArray([255, 255, 255, 127, 1, 2, 3]), PackedByteArray([4, 0, 0, 0, 24, 0, 0, 0]), PackedByteArray([8, 0, 0, 0, 27, 0, 0, 0, 255, 255, 255, 255])]:
		var raw := StreamPeerTCP.new()
		raw.connect_to_host("127.0.0.1", Link.PORT)
		for i in 10:
			raw.poll()
			await process_frame
		raw.put_data(bytes)
		await rest(0.1)
	expect(host.count == 2, "noise does not count as a friend")
	guests[0].send(guests[0].peers[0], {"t": 5})
	await rest(0.2)
	expect(host.count == 1, "whoever talks nonsense is sent away")
	host.close()
	await rest(0.2)
	expect(guests[1].get_meta("why") == "lost", "the end of the host is noticed")
	# What is said is checked.
	var rng := RandomNumberGenerator.new()
	var crews := [LevelGen.random_crew(rng, 3), LevelGen.random_crew(rng, 3)]
	var start := {"card": 2, "setup": {"seed": 5, "game": 2, "mode": "match", "first": 0, "crews": crews, "biome": "reef"}, "scenery": 9, "drivers": [-1, -1], "owners": [0, 1], "flags": [2, 0, 1, 3], "tones": [1, 0, 2, 3]}
	expect(Link.fair_start(start) and Link.fair_start(bytes_to_var(var_to_bytes(start))), "a proper start passes")
	for change in [["card", 99], ["owners", [0]], ["owners", [0, 7]], ["drivers", ["a", 1]], ["scenery", "x"], ["setup", 3], ["flags", [0, 0, 1, 2]], ["flags", [0, 1]], ["tones", [0, 0, 1, 2]], ["tones", [0, 1]], ["tones", "x"]]:
		var other := start.duplicate(true); other[change[0]] = change[1]
		expect(not Link.fair_start(other), "a start with a wrong %s does not" % change[0])
	for change in [["biome", "moon"], ["mode", "duel"], ["crews", [crews[0]]], ["crews", [crews[0], [{"kind": "whale", "module": "saw"}]]], ["waves", []], ["first", 2]]:
		var other := start.duplicate(true); other.setup[change[0]] = change[1]
		expect(not Link.fair_start(other), "nor with a wrong %s in the setup" % change[0])
	var b := LevelGen.make(start.setup)
	var mine: int = b.team(0)[0].id
	var packed := Link.wrap([b, b.clone()])
	var boards := Link.unwrap(packed)
	expect(boards.size() == 2 and boards[1].checksum() == b.checksum() and packed.size() < 8000, "a board travels whole in %d bytes" % packed.size())
	expect(Link.unwrap(PackedByteArray()).is_empty() and Link.unwrap(var_to_bytes([{"units": 3}]).compress(FileAccess.COMPRESSION_DEFLATE)).is_empty() and Link.unwrap(var_to_bytes(7).compress(FileAccess.COMPRESSION_DEFLATE)).is_empty(), "nonsense makes no board")
	expect(Link.fair_seats({"drivers": [-1, 1], "owners": [0, 1], "missing": {1: 30}}, 2) and not Link.fair_seats({"drivers": [-1, 1], "owners": [0, 1], "missing": {5: 30}}, 2) and not Link.fair_seats({"drivers": [-1], "owners": [0, 1], "missing": {}}, 2), "who sits where is checked too")
	expect(Link.fair_command({"t": "move", "id": mine, "to": b.team(0)[0].pos}, b), "a command for one's own animal passes")
	for wrong in [{}, {"t": "move"}, {"t": "move", "id": b.team(1)[0].id, "to": Vector2i.ZERO}, {"t": "move", "id": mine, "to": "x"}, {"t": "attack", "id": mine, "weapon": "nuke", "at": Vector2i.ZERO, "turn": 0}, {"t": "attack", "id": mine, "weapon": "base", "at": Vector2i(900, 0), "turn": 0}]:
		expect(not Link.fair_command(wrong, b), "but not %s" % [wrong])
	expect(Link.kind_of("25.1.2.3") == "hamachi" and Link.kind_of("100.101.1.1") == "tailscale" and Link.kind_of("192.168.1.4") == "home" and Link.kind_of("10.147.1.2", "ZeroTier One") == "zerotier" and Link.kind_of("127.0.0.1") == "" and Link.kind_of("fe80::1") == "", "addresses are told apart")
	var routes := "Iface\tDestination\tGateway\tFlags\tRefCnt\tUse\tMetric\tMask\neth0\t00001FAC\t00000000\t0001\t0\t0\t0\t0000FFFF\neth1\t0001A8C0\t00000000\t0001\t0\t0\t0\t00FFFFFF\neth0\t00000000\t01001FAC\t0003\t0\t0\t0\t00000000"
	expect(Link.linux_broadcasts(routes) == ["172.31.255.255", "192.168.1.255"], "Linux discovery uses the actual LAN subnet masks")
	print("LINK TEST %s" % ("PASS" if bad == 0 else "FAILED"))
	quit(bad)
