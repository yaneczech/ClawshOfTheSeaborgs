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
## Two games with the same number must play by the same rules, or they go out of step in the middle of a match.
const RULES := [12, "c60a98a36429fcc5"]
func rules_unchanged() -> void:
	var text := ""
	for part in ["hex", "defs", "borg", "battle", "level_gen", "brain"]:
		for line in FileAccess.get_file_as_string("res://game/core/%s.gd" % part).split("\n"):
			var bare := line.get_slice("##", 0).strip_edges(false, true)
			if bare.strip_edges() != "" and not bare.strip_edges().begins_with("#"): text += bare + "\n"
	var now := [Link.PROTOCOL, text.sha256_text().left(16)]
	expect(now == RULES, "the rules are those of protocol %d. If they play differently than in the last release, raise Link.PROTOCOL; then write %s here" % [RULES[0], now])

func versions(host: Link) -> void:
	var said := []
	host.mismatched.connect(func(why): said.append(why))
	for step in [[-1, "host_newer", "friend_older"], [1, "host_older", "friend_newer"]]:
		var one := fresh()
		one.protocol += step[0]
		one.set_meta("why", "")
		one.ended.connect(func(why): one.set_meta("why", why))
		one.join("127.0.0.1:%d" % Link.PORT)
		await rest(0.3)
		expect(one.get_meta("why") == step[1] and said == [step[2]] and host.count == 0, "another version stays outside and both hear who should update: " + step[1])
		said.clear()
		one.queue_free()
	var old := fresh()
	old.waiting = true
	old.ended.connect(func(why): said.append(why))
	old.hear(Link.Peer.new(Link.Wire.new(StreamPeerTCP.new())), {"t": "no", "why": "version"})
	expect(said == ["host_older"], "version 0.6 does not say its number and is the older one")
	old.queue_free()
	if host.ear != null:
		var scout := fresh()
		scout.protocol += 1
		scout.search()
		await rest(0.6)
		expect(scout.found.is_empty() and not scout.others.is_empty() and scout.others.values().all(func(o): return not scout.newer(o[1])), "a game with another version is seen around, but apart")
		scout.queue_free()

func run() -> void:
	rules_unchanged()
	var host := fresh()
	expect(host.host(Link.PORT), "a host opens")
	await versions(host)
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
	var start := {"card": 2, "setup": {"seed": 5, "game": 2, "mode": "match", "first": 0, "crews": crews, "biome": "reef"}, "scenery": 9, "drivers": [-1, -1], "owners": [0, 1], "flags": [2, 0, 1, 3], "tones": [1, 0, 2, 3], "clock": 90}
	expect(Link.fair_start(start) and Link.fair_start(bytes_to_var(var_to_bytes(start))), "a proper start passes")
	for change in [["card", 99], ["owners", [0]], ["owners", [0, 7]], ["drivers", ["a", 1]], ["scenery", "x"], ["setup", 3], ["flags", [0, 0, 1, 2]], ["flags", [0, 1]], ["tones", [0, 0, 1, 2]], ["tones", [0, 1]], ["tones", "x"], ["clock", 1], ["clock", "x"], ["clock", null]]:
		var other := start.duplicate(true); other[change[0]] = change[1]
		expect(not Link.fair_start(other), "a start with a wrong %s does not" % change[0])
	for change in [["biome", "moon"], ["mode", "duel"], ["crews", [crews[0]]], ["crews", [crews[0], [{"kind": "whale", "module": "saw"}]]], ["waves", []], ["first", 2]]:
		var other := start.duplicate(true); other.setup[change[0]] = change[1]
		expect(not Link.fair_start(other), "nor with a wrong %s in the setup" % change[0])
	expect(Link.fair_say({"t": "say", "quick": 0}) == {"quick": 0} and Link.fair_say({"quick": Link.PHRASES}).is_empty() and Link.fair_say({"quick": -1}).is_empty() and Link.fair_say({"quick": "x"}).is_empty(), "a ready-made line is one of ours")
	expect(Link.fair_say({"text": "  Ahoj\nkrabe  "}) == {"text": "Ahoj krabe"} and Link.fair_say({"text": "a" + String.chr(0x202e) + "b" + String.chr(0x200b) + String.chr(7)}) == {"text": "ab"}, "own words come as one clean line")
	expect(Link.fair_say({"text": " " + String.chr(0x200b)}).is_empty() and Link.fair_say({"text": 5}).is_empty() and Link.fair_say({}).is_empty() and Link.fair_say({"text": "x".repeat(5000)}).is_empty() and Link.fair_say({"text": "x".repeat(200)}).text.length() == Link.LONG, "nothing, nonsense and novels do not")
	var pictures := ""
	for i in Link.FACES:
		pictures += String.chr(Link.EMOJI + i)
		expect(Chat.letters().has_char(Link.EMOJI + i), "chat font contains emoji %d" % i)
	expect(Link.clean("a" + pictures + String.chr(Link.EMOJI + Link.FACES)) == "a" + pictures and Ui.font().has_char(65), "only pictures that exist")
	for tongue in ["cs", "en"]:
		Words.talk(tongue)
		expect(Words.CHAT.quick.size() == Link.PHRASES and Words.CHAT.faces.size() == Link.FACES and Words.NET.clocks.size() == Link.CLOCKS.size(), "every phrase and every limit has its words in " + tongue)
	expect(Link.fair_clock({"turn": 5, "left": 30}) and not Link.fair_clock({"turn": 5, "left": 9999}) and not Link.fair_clock({"turn": -1, "left": 3}) and not Link.fair_clock({"left": 3}), "the clock is checked")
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
