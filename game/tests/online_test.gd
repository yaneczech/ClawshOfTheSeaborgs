extends SceneTree
## The way over the internet with a made-up Epic: codes, pieces, rooms, a break of the internet, and somebody who does not speak our language.
## One copy hosts and starts the others by itself. Godot --headless --path . -s res://game/tests/online_test.gd
const Fake := preload("res://game/tests/eos_fake.gd")
var bad := 0
var role := OS.get_environment("ROLE")
var folder := OS.get_environment("FAKE_EOS")
class Ether:
	var sent := []
	func set_target_peer(_id) -> void: pass
	func set_transfer_mode(_mode) -> void: pass
	func put_packet(piece) -> int:
		sent.append(piece)
		return OK

func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", role, " ", what)
	if not ok: bad += 1
func rest(seconds: float) -> void: await create_timer(seconds).timeout
func until(test: Callable, what: String, seconds := 15.0) -> void:
	var late := Time.get_ticks_msec() + seconds * 1000
	while not test.call() and Time.get_ticks_msec() < late: await process_frame
	expect(test.call(), what)
func fresh() -> Link:
	var one := Link.new()
	root.add_child(one)
	one.set_meta("why", "")
	one.ended.connect(func(why): one.set_meta("why", why))
	return one
func file(label: String) -> String: return folder.path_join(label)
func say(label: String, text := "x") -> void: FileAccess.open(file(label), FileAccess.WRITE).store_string(text)
func said(label: String) -> bool: return FileAccess.file_exists(file(label))
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	if role == "":
		role = "host"
		folder = OS.get_user_data_dir().path_join("eos_%d" % OS.get_process_id())
		OS.set_environment("FAKE_EOS", folder)
	call_deferred("run")
func run() -> void:
	if role == "host": plain()
	Fake.plug()
	if role == "host": await host()
	else: await guest()
	print("ONLINE TEST %s %s" % [role, "PASS" if bad == 0 else "FAILED"])
	quit(bad)

func plain() -> void:
	var codes := {}
	for i in 300: codes[Online.new_code()] = true
	expect(codes.size() > 295 and codes.keys().all(func(c): return Online.read_code(c) == c), "codes are different and readable")
	expect(Online.read_code(" 123-456 789\n") == "123456789" and Online.read_code("012–345–678") == "012345678", "however it is written")
	expect(["", "12345678", "1234567890", "12a456789", "192.168.1.25", "10.0.0.5:24816"].all(func(t): return Online.read_code(t) == ""), "an address is not a code")
	expect(Online.show_code("012345678") == "012-345-678", "shown in threes")
	var from := Time.get_ticks_msec()
	var names := [Online.seal("123456789", "list"), Online.seal("123456789", "line"), Online.seal("123456780", "list")]
	expect(names[0] != names[1] and names[0] != names[2] and names.all(func(n): return n.length() == 32), "two names of one room")
	expect(Time.get_ticks_msec() - from < 400, "and nobody waits for them")
	for size in [1, Online.PIECE - 1, Online.PIECE, Online.PIECE + 1, 250000]:
		var bytes := PackedByteArray()
		bytes.resize(size)
		for i in mini(size, 5000): bytes[i] = i * 7 % 256
		var back := PackedByteArray()
		var pieces := Online.split(bytes)
		for piece in pieces: back.append_array(piece.slice(1))
		expect(back == bytes and pieces.all(func(p): return p.size() <= Online.PIECE + 1) and pieces.back()[0] == 0 and pieces.slice(0, -1).all(func(p): return p[0] == 1), "%d bytes in %d pieces" % [size, pieces.size()])
	for packet in [PackedByteArray(), PackedByteArray([0]), PackedByteArray([7, 1, 2]), PackedByteArray([0, 1, 2, 3, 4, 5, 6, 7, 8]), PackedByteArray([0]) + var_to_bytes([1, 2]), PackedByteArray([0]) + var_to_bytes({"t": 5})]:
		var room := Online.Room.new()
		var line := Online.Line.new()
		line.room = room
		line.id = 5
		line.state = Link.OPEN
		room.hosting = true
		room.lines[5] = line
		line.feed(packet)
		expect(line.state == Link.GONE and line.why == "fault" and room.lines.is_empty(), "nonsense ends the line")
	var early := Online.Room.new()
	early.peer = Ether.new()
	early.send(5, {"t": "welcome"})
	expect(early.state == Link.OPENING and early.peer.sent.size() == 1, "a friend who comes before the room is on the list hears an answer")

func host() -> void:
	expect(Online.possible(), "possible with a plugin and keys")
	Online.keys.client_id = ""
	expect(not Online.possible(), "impossible without them")
	Online.keys.client_id = "made-up"
	Fake.World.offline = true
	var none := fresh()
	expect(none.host_far("111111111"), "tries")
	await until(func(): return none.get_meta("why") == "net_off", "no internet and it says so")
	Fake.World.offline = false
	var lost := fresh()
	lost.join("222222222")
	await until(func(): return lost.get_meta("why") == "no_room", "a wrong code")
	expect(Online.seal("123456789", "list") == "cbdd78d97bce0fd5ac37f517e2702072", "the name of a room is the same in every version")
	var link := fresh()
	link.host_far("123456789")
	await until(func(): return link.room.state == Link.OPEN, "a room opens")
	expect(Fake.asked.slice(0, 5) == PackedStringArray(["device", "device", "login", "user", "open"]), "signs in once and without an account: " + ",".join(Fake.asked))
	var own := fresh()
	own.join("123-456-789")
	await until(func(): return own.get_meta("why") == "same_computer", "this computer cannot be its own guest")
	for i in 2: OS.set_environment("ROLE", "guest%d" % i); OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://game/tests/online_test.gd", "--log-file", file("guest%d.log" % i)])
	var heard := []
	link.news.connect(func(who, m): heard.append([who, m]))
	await until(func(): return link.count == 2, "two friends get in", 30.0)
	await until(func(): return heard.size() == 2 and heard.all(func(h): return h[1].t == "big" and h[1].data.size() == 200000 and h[1].data[199999] == 9), "a big message from each arrives whole")
	link.tell({"t": "big", "data": range(30000)})
	await until(func(): return said("guest0.big") and said("guest1.big"), "and one from the host")
	# A short break of Epic's list: the friends inside do not notice, the room comes back by itself.
	link.open = false
	Online.REOPEN = 300
	var before := link.room.lobby
	DirAccess.remove_absolute(file(before + ".room"))
	Online.api.lobby_interface_lobby_member_status_received.emit({"lobby_id": before, "target_user_id": Online.hub.user, "current_status": 5})
	await until(func(): return link.room.lobby not in ["", before] and not link.room.listing, "the room is put back on the list")
	expect(link.count == 2, "with everybody inside")
	Online.api.connect_interface_auth_expiration.emit({})
	await until(func(): return not Online.hub.stale and not Online.hub.busy, "the sign-in is renewed")
	# A friend falls out and comes back with a ticket, by the same code.
	var backs := []
	link.returned.connect(func(who): backs.append(who))
	say("drop")
	await until(func(): return backs.size() == 1, "a friend comes back to the same seat")
	expect(link.count == 2, "and is there once")
	# The line of the host itself goes down.
	link.room.peer.close()
	await until(func(): return backs.size() == 3, "the host comes back and so do both friends", 30.0)
	var goodbyes := []
	link.left.connect(func(who, meant): goodbyes.append(meant))
	say("bye")
	await until(func(): return goodbyes == [true], "a goodbye arrives before the line closes")
	link.close()
	await until(func(): return said("guest1.why"), "the other one hears that it is over")
	expect(FileAccess.get_file_as_string(file("guest1.why")) in ["left", "closed", "lost"], "in words: " + FileAccess.get_file_as_string(file("guest1.why")))
	await until(func(): return Online.hub.rooms.is_empty() and Array(DirAccess.get_files_at(folder)).all(func(f): return not f.ends_with(".room")), "no room stays behind")

func guest() -> void:
	if role == "guest0":
		var old := fresh()
		old.protocol -= 1
		old.join("123456789")
		await until(func(): return old.get_meta("why") == "host_newer", "another version finds the room and hears who should update", 20.0)
		old.queue_free()
	Online.REACH = 2000
	var link := fresh()
	var big := [false]
	var count_on := func(one: Link): one.news.connect(func(_who, m): if m.t == "big" and m.data == range(30000): big[0] = true)
	count_on.call(link)
	link.join("123 456 789")
	await until(func(): return link.me > 0, "let in")
	var bytes := PackedByteArray()
	bytes.resize(200000)
	bytes[199999] = 9
	link.tell({"t": "big", "data": bytes})
	await until(func(): return big[0], "a big message arrives")
	say(role + ".big")
	var ticket := link.ticket
	if role == "guest0":
		await until(func(): return said("drop"), "drops")
		link.peers[0].wire.cut()
		await until(func(): return link.get_meta("why") != "", "knows it")
		link = await again(ticket)
	while link.get_meta("why") == "" and not said("bye"): await process_frame
	if link.get_meta("why") != "": link = await again(ticket)
	if role == "guest0":
		await until(func(): return said("bye"), "says goodbye", 40.0)
		link.part()
		await rest(1.5)
		return
	await until(func(): return link.get_meta("why") != "", "the host ends it", 40.0)
	say("guest1.why", link.get_meta("why"))

func again(ticket: String) -> Link:
	for i in 12:
		var link := fresh()
		link.ticket = ticket
		link.join("123456789")
		while link.me < 1 and link.get_meta("why") == "": await process_frame
		if link.me > 0: return link
		await rest(0.5)
	expect(false, "finds the way back")
	return fresh()
