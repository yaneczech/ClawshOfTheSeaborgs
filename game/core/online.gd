class_name Online
extends Node
## Games over the internet through Epic Online Services: no server of ours, no account and no VPN for the players.
## Epic only finds the host by a code of nine digits and helps the two computers through their routers;
## the game itself travels between them, or through a relay of Epic when there is no other way.
## Everything goes through the singleton of the plugin and nothing here names its classes, so the game also runs without it.

const KEYS := ["product_id", "sandbox_id", "deployment_id", "client_id", "client_secret"]
const FILE := "res://eos_credentials.cfg"      # not in the repository, see game/online/README.md
const DIGITS := 9
const ROUNDS := 4000               # the list of rooms is public; this makes guessing the code from it slow, not impossible
const PIECE := 1000                # Epic carries 1170 bytes at once, a whole board needs more
const PATIENCE := 60000            # ms for everything between typing the code and the first word; every step has its own limit
static var REACH := 15000          # ms for the two computers to find the way to each other, the relay included
static var REOPEN := 4000          # ms before a room that Epic has lost is opened again
const BUCKET := "clawsh"
# From the headers of the SDK.
const SUCCESS := 0
const NO_CONNECTION := 1
const INVALID_USER := 3
const DUPLICATE := 24
const TIMED_OUT := 27
const DEVICE_ID := 10              # the kind of sign-in that needs no account
const TEXT := 3                    # an attribute that is a string
const FULL := 2000                 # packets read within one frame, the rest waits
const UNREAD := 400                # messages a friend may have waiting; nobody plays that fast
const ANSWER := 30000              # ms, a little more than the patience of the SDK itself

static var api: Object             # the plugin; the tests put a stand-in here
static var make_peer := func() -> Object: return ClassDB.instantiate("EOSGMultiplayerPeer")
static var keys := {}
static var looked := false
static var hub: Online

signal settled
var user := ""                     # our own number at Epic; it belongs to this computer and to no name
var stale := false                 # Epic wants to see the sign-in again
var retry := 0                     # when to try that once more
var problem := ""                  # a key of Words.NET
var said := ""                     # the number of the last refusal, for whoever sets this up
var busy := false
var made := false
var rooms: Array[Room] = []

## What the plugin asks for: any object with the right properties.
class Bag extends RefCounted:
	var all := {}
	func _init(what := {}) -> void: all = what
	func _get(key: StringName) -> Variant: return all.get(String(key))

## One friend at the other end; to Link it is the same as a wire of the home network.
class Line extends RefCounted:
	var state := Link.OPENING
	var why := ""                  # why it is gone, a key of Words.NET
	var room: Room
	var id := 0
	var came: Array[Dictionary] = []
	var part := PackedByteArray()
	var over := false              # the other end is gone, but what it said last may still be on the way
	func patience() -> int: return PATIENCE
	func poll() -> void: pass      # the hub does that for all at once
	func pending() -> bool: return not came.is_empty()
	func take() -> Variant: return came.pop_front()
	func put(message: Dictionary) -> void:
		if state == Link.OPEN and room.lines.get(id) == self: room.send(id, message)
	func cut() -> void:
		if state == Link.GONE: return
		state = Link.GONE
		room.drop(self)
	func feed(packet: PackedByteArray) -> void:
		if state != Link.OPEN: return
		if packet.size() < 2 or packet[0] > 1 or part.size() + packet.size() - 1 > Link.ROOM or came.size() >= UNREAD:
			fail("fault")
			return
		part.append_array(packet.slice(1))
		if packet[0] == 1: return
		var message = bytes_to_var(part) if part.size() >= 8 else null
		part = PackedByteArray()
		if message is Dictionary and message.get("t") is String: came.append(message)
		else: fail("fault")
	func fail(reason: String) -> void:
		if state == Link.GONE: return
		why = reason
		cut()

## One meeting: the host's with everybody in it, or a guest's with the host alone.
class Room extends RefCounted:
	var code := ""
	var hosting := false
	var state := Link.OPENING
	var problem := ""
	var peer: Object
	var lines := {}                # number of the friend -> Line
	var arrivals: Array[Line] = []
	var lobby := ""
	var again := 0                 # when to open the room again, 0 for never
	var listing := false           # Epic is just putting it on the list
	var late := 0                  # a guest does not wait for the host longer than that
	var closes := 0                # when it may go, so that the last words get out
	func send(id: int, message: Dictionary) -> void:
		if peer == null or state == Link.GONE: return      # a friend may get in before the room is on the list
		peer.set_target_peer(id)
		peer.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_RELIABLE)
		for piece in Online.split(var_to_bytes(message)):
			if peer.put_packet(piece) != OK:
				if lines.has(id): lines[id].fail.call_deferred("lost")
				return
	## The number may meanwhile belong to somebody else, or to the same friend on a new line.
	func drop(line: Line) -> void:
		if lines.get(line.id) != line: return
		lines.erase(line.id)
		if not hosting: leave()
		elif peer != null and not line.over: peer.disconnect_peer(line.id)
	## Says nothing any more and lets the others go.
	func leave() -> void:
		state = Link.GONE
		again = 0
		for line in lines.values(): line.state = Link.GONE
		lines.clear()
		arrivals.clear()
		if peer != null: peer.close()
		peer = null
	func fail(why: String) -> void:
		problem = why
		for line in lines.values(): line.why = why
		leave()

# --- the code ------------------------------------------------------------------------------

static func new_code() -> String:
	var number := 0
	# Every number equally likely: what is left over at the top is thrown again.
	while true:
		number = Crypto.new().generate_random_bytes(4).decode_u32(0)
		if number < 4_000_000_000: break
	return str(number % 1_000_000_000).lpad(DIGITS, "0")

## The digits of a code however it was written, or "" when it is none.
static func read_code(text: String) -> String:
	var result := ""
	for c in text.strip_edges():
		if c in " -\u00a0\u2013": continue
		if c < "0" or c > "9": return ""
		result += c
	return result if result.length() == DIGITS else ""

static func show_code(code: String) -> String: return "%s-%s-%s" % [code.substr(0, 3), code.substr(3, 3), code.substr(6, 3)]

## What Epic may know of the code: `use` tells the name on the public list from the name of the line,
## which only somebody with the code can work out. It must stay the same in every version: friends with
## different ones have to meet, only then Link can tell them who should update.
static func seal(code: String, use: String) -> String:
	var bytes := ("clawsh:%s:%s" % [use, code]).to_utf8_buffer()
	for i in ROUNDS: bytes = _hash(bytes)
	return bytes.hex_encode().left(32)

static func _hash(bytes: PackedByteArray) -> PackedByteArray:
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(bytes)
	return hasher.finish()

## A message in pieces; the first byte says whether another one follows.
static func split(bytes: PackedByteArray) -> Array[PackedByteArray]:
	var pieces: Array[PackedByteArray] = []
	var from := 0
	while true:
		var piece := PackedByteArray([1 if from + PIECE < bytes.size() else 0])
		piece.append_array(bytes.slice(from, from + PIECE))
		pieces.append(piece)
		from += PIECE
		if from >= bytes.size(): return pieces
	return pieces

# --- Epic ----------------------------------------------------------------------------------

## Whether this copy of the game can play over the internet at all: it needs the plugin and our numbers from Epic.
static func possible() -> bool:
	if not looked:
		looked = true
		var file := ConfigFile.new()
		if file.load(OS.get_environment("SEABORGS_EOS") if OS.has_environment("SEABORGS_EOS") else FILE) == OK:
			for key in KEYS: keys[key] = str(file.get_value("eos", key, "")).strip_edges()
		if api == null and Engine.has_singleton("IEOS"): api = Engine.get_singleton("IEOS")
	return api != null and KEYS.all(func(key): return keys.get(key, "") != "")

static func service() -> Online:
	if not is_instance_valid(hub):
		hub = Online.new()
		hub.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child(hub)
	return hub

func _process(_delta: float) -> void:
	if not made: return
	api.tick()
	var now := Time.get_ticks_msec()
	if retry > 0 and now >= retry: renew()
	for room in rooms.duplicate():
		pump(room)
		if room.closes > 0 and now >= room.closes: room.leave()
		if room.state == Link.GONE:
			rooms.erase(room)
			forget_lobby(room)
		elif room.again > 0 and now >= room.again and not room.listing:
			room.again = 0
			if room.peer == null: open_room(room)
			else: list_room(room)

## The room should not stay on the list when the game ends, so Epic gets a moment to hear about it.
func _exit_tree() -> void:
	var last := []
	for room in rooms:
		room.leave()
		if room.lobby != "" and made: last.append(forget_lobby(room))
	rooms.clear()
	if made:
		for i in 60:
			if last.all(func(one): return one == null or one.is_done()): break
			api.tick()
			OS.delay_msec(10)
		for pair in [[api.connect_interface_auth_expiration, refresh], [api.connect_interface_login_status_changed, signed], [api.lobby_interface_lobby_member_status_received, lobby_news]]:
			if pair[0].is_connected(pair[1]): pair[0].disconnect(pair[1])
		api.platform_interface_release()
		api.platform_interface_shutdown()
	made = false
	if hub == self: hub = null

func pump(room: Room) -> void:
	if room.peer == null: return
	room.peer.poll()
	var gone: bool = room.peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED
	if not gone:
		for turn in FULL:
			if room.peer == null or room.peer.get_available_packet_count() <= 0: break
			var from: int = room.peer.get_packet_peer()
			var packet: PackedByteArray = room.peer.get_packet()
			if room.lines.has(from): room.lines[from].feed(packet)
	if room.peer == null: return
	if not gone and room.peer.get_available_packet_count() > 0: return      # first everything they still managed to say
	if not room.hosting:
		if gone or room.lines.has(1) and room.lines[1].over or room.state == Link.OPENING and Time.get_ticks_msec() > room.late: room.fail("room_silent" if room.state == Link.OPENING else "lost")
		return
	for line in room.lines.values(): if gone or line.over: lose(line)
	if not gone: return
	# The whole line of the host is down. The friends will call the same code again, so it has to be there.
	room.peer.close()
	room.peer = null
	room.again = Time.get_ticks_msec() + REOPEN

## Waits for one answer of Epic, but not for ever.
func answer(request: Object) -> Dictionary:
	if request == null: return {"result_code": -1}
	var late := Time.get_ticks_msec() + ANSWER
	while not request.is_done():
		if Time.get_ticks_msec() > late: return {"result_code": TIMED_OUT}
		await (Engine.get_main_loop() as SceneTree).process_frame
	return request.get_result()

func reason(result: int) -> String:
	said = " (result %d of Epic)" % result
	return "net_off" if result in [NO_CONNECTION, TIMED_OUT] else "epic"

## "" when Epic knows this computer, else a key of Words.NET.
func sign_in() -> String:
	if user != "" and not stale: return ""
	if busy:
		await settled
		return problem
	busy = true
	problem = await log_in()
	busy = false
	settled.emit()
	return problem

func log_in() -> String:
	if not made and not start(): return "epic"
	var got := await answer(api.connect_interface_create_device_id(Bag.new({"device_model": OS.get_name()})))
	if got.result_code not in [SUCCESS, DUPLICATE]: return reason(got.result_code)
	# The name is the same for everybody: who plays is nobody's business.
	got = await answer(api.connect_interface_login(Bag.new({
		"credentials": Bag.new({"token": null, "type": DEVICE_ID}),
		"user_login_info": Bag.new({"display_name": "Seaborg", "nsa_id_token": ""})})))
	if got.result_code == INVALID_USER and got.get("continuance_token") != null:
		got = await answer(api.connect_interface_create_user(Bag.new({"continuance_token": got.continuance_token})))
	if got.result_code != SUCCESS: return reason(got.result_code)
	user = str(got.get("local_user_id", ""))
	stale = false
	return "" if user != "" else "epic"

func start() -> bool:
	if not possible(): return false
	if not api.platform_interface_is_initialized() and api.platform_interface_initialize(Bag.new({"product_name": "Clawsh of the Seaborgs",
		"product_version": str(ProjectSettings.get_setting("application/config/version")), "android_internal_directory": "", "android_external_directory": ""})) != SUCCESS: return false
	var options := {"encryption_key": "", "cache_directory": ProjectSettings.globalize_path("user://eos"), "flags": 6,      # without the overlay
		"is_server": false, "override_country_code": "", "override_locale_code": "", "tick_budget_in_milliseconds": 0,
		"task_network_timeout_seconds": 10.0, "rtc_options": null}
	options.merge(keys)
	if not api.platform_interface_create(Bag.new(options)): return false
	made = true
	# About once an hour Epic wants to see the sign-in again; a match must not notice.
	if not api.connect_interface_auth_expiration.is_connected(refresh): api.connect_interface_auth_expiration.connect(refresh)
	if not api.connect_interface_login_status_changed.is_connected(signed): api.connect_interface_login_status_changed.connect(signed)
	if not api.lobby_interface_lobby_member_status_received.is_connected(lobby_news): api.lobby_interface_lobby_member_status_received.connect(lobby_news)
	return true

func refresh(_data: Dictionary) -> void:
	stale = true
	renew()

func renew() -> void:
	retry = 0
	if stale and await sign_in() != "": retry = Time.get_ticks_msec() + 20000

func signed(data: Dictionary) -> void:
	if data.get("current_status") == 0 and data.get("local_user_id") == user:
		stale = true
		if retry == 0: retry = Time.get_ticks_msec() + 1000

# --- rooms ---------------------------------------------------------------------------------

func host(code: String) -> Room:
	var room := meet(code, true)
	open_room(room)
	return room

func join(code: String) -> Room:
	var room := meet(code, false)
	var line := Line.new()
	line.room = room
	line.id = 1
	room.lines[1] = line
	find_room.call_deferred(room)      # it may fail at once, and Link does not have its line yet
	return room

func meet(code: String, hosting: bool) -> Room:
	# The same line cannot be used twice, so what is still saying goodbye there has to hurry.
	for old in rooms.duplicate():
		if old.code != code or old.hosting != hosting: continue
		old.leave()
		rooms.erase(old)
		forget_lobby(old)
	var room := Room.new()
	room.code = code
	room.hosting = hosting
	rooms.append(room)
	return room

func open_room(room: Room) -> void:
	var why := await sign_in()
	if room.state == Link.GONE: return
	if why != "":
		not_yet(room, why)
		return
	var peer: Object = make_peer.call()
	peer.set_auto_accept_connection_requests(true)      # the name of the line is the key
	if peer.create_server(Online.seal(room.code, "line")) != OK:
		not_yet(room, "epic")
		return
	room.peer = peer
	peer.peer_connected.connect(func(id: int):
		if room.state == Link.GONE: return
		var line := Line.new()
		line.room = room
		line.id = id
		line.state = Link.OPEN
		if room.lines.has(id): lose(room.lines[id])      # the same friend, sooner than we heard that the old line is dead
		room.lines[id] = line
		room.arrivals.append(line))
	peer.peer_disconnected.connect(func(id: int): if room.lines.has(id): room.lines[id].over = true)
	list_room(room)

## A room that has never opened is given up at once, one with a match in it is not.
func not_yet(room: Room, why: String) -> void:
	if room.state == Link.OPENING: room.fail(why)
	else:
		room.problem = why
		room.again = Time.get_ticks_msec() + REOPEN

static func lose(line: Line) -> void:
	line.state = Link.GONE
	line.room.lines.erase(line.id)

## Puts the room on Epic's list. Friends already inside do not depend on it.
func list_room(room: Room) -> void:
	if room.listing: return
	room.listing = true
	await put_on_list(room)
	room.listing = false

func put_on_list(room: Room) -> void:
	var why := await sign_in()
	if room.state == Link.GONE: return
	if why == "": why = await list_lobby(room)
	if why == "" and room.lobby == "": why = "epic"      # gone again before it was finished
	if room.state == Link.GONE:
		forget_lobby(room)
		return
	if why == "":
		room.problem = ""
		room.state = Link.OPEN
	else: not_yet(room, why)

func list_lobby(room: Room) -> String:
	forget_lobby(room)
	var got := await answer(api.lobby_interface_create_lobby(Bag.new({"local_user_id": user, "max_lobby_members": Link.MOST + 1, "permission_level": 0,
		"presence_enabled": false, "allow_invites": false, "bucket_id": BUCKET, "disable_host_migration": true, "enable_rtc_room": false, "local_rtc_options": {},
		"lobby_id": "", "enable_join_by_id": false, "rejoin_after_kick_requires_invite": false, "crossplay_opt_out": false, "rtc_room_join_action_type": 0,
		"allowed_platform_ids": PackedInt64Array()})))
	if got.result_code != SUCCESS: return reason(got.result_code)
	room.lobby = str(got.lobby_id)
	if room.state == Link.GONE: return "lost"
	var change: Dictionary = api.lobby_interface_update_lobby_modification(Bag.new({"local_user_id": user, "lobby_id": room.lobby}))
	if change.result_code != SUCCESS: return reason(change.result_code)
	var added: int = change.lobby_modification.add_attribute(Bag.new({"key": "ROOM", "value": Online.seal(room.code, "list"), "value_type": TEXT, "visibility": 0}))
	if added != SUCCESS: return reason(added)
	got = await answer(api.lobby_interface_update_lobby(Bag.new({"lobby_modification": change.lobby_modification})))
	return "" if got.result_code == SUCCESS else reason(got.result_code)

func forget_lobby(room: Room) -> Object:
	if room.lobby == "" or not made: return null
	var id := room.lobby
	room.lobby = ""
	return api.lobby_interface_destroy_lobby(Bag.new({"local_user_id": user, "lobby_id": id}))

## The list has lost our room, perhaps with a short break of the internet: open it again for whoever comes back.
func lobby_news(data: Dictionary) -> void:
	for room in rooms:
		if room.lobby == "" or room.lobby != data.get("lobby_id") or data.get("current_status") not in [2, 3, 5]: continue
		if data.get("current_status") != 5 and data.get("target_user_id") != user: continue
		room.lobby = ""
		if room.state == Link.OPEN: room.again = Time.get_ticks_msec() + REOPEN

func find_room(room: Room) -> void:
	var why := await sign_in()
	if room.state == Link.GONE: return
	var owner := ""
	if why == "":
		var found := await find_owner(room.code)
		if room.state == Link.GONE: return
		why = found[0]
		owner = found[1]
	if why != "":
		room.fail(why)
		return
	var peer: Object = make_peer.call()
	if peer.create_client(Online.seal(room.code, "line"), owner) != OK:
		room.fail("epic")
		return
	room.peer = peer
	room.late = Time.get_ticks_msec() + REACH
	peer.peer_connected.connect(func(id: int):
		if id != 1 or not room.lines.has(1): return
		room.state = Link.OPEN
		room.lines[1].state = Link.OPEN)
	peer.peer_disconnected.connect(func(id: int): if id == 1 and room.lines.has(1): room.lines[1].over = true)

## [why not, whose room it is]
func find_owner(code: String) -> Array:
	var search: Dictionary = api.lobby_interface_create_lobby_search(Bag.new({"max_results": 5}))
	if search.result_code != SUCCESS: return [reason(search.result_code), ""]
	var asked: int = search.lobby_search.set_parameter(Bag.new({"key": "ROOM", "value": Online.seal(code, "list"), "value_type": TEXT, "comparison_op": 0}))
	if asked != SUCCESS: return [reason(asked), ""]
	var got := await answer(search.lobby_search.find(Bag.new({"local_user_id": user})))
	if got.result_code != SUCCESS: return ["no_room" if got.result_code == 18 else reason(got.result_code), ""]
	var ours := false
	for i in search.lobby_search.get_search_result_count(Bag.new()):
		var one: Dictionary = search.lobby_search.copy_search_result_by_index(Bag.new({"lobby_index": i}))
		if one.result_code != SUCCESS: continue
		var owner := str(one.lobby_details.get_lobby_owner(Bag.new()))
		if owner == user: ours = true
		elif owner != "": return ["", owner]
	return ["same_computer" if ours else "no_room", ""]

# --- does it work? -------------------------------------------------------------------------

## `-- --online-self-test`: signs in, opens a room and looks for it, all with one computer.
## 0 works, 1 the library or the keys are missing, 2 Epic does not agree with something.
static func check() -> int:
	if not possible():
		print("ONLINE FAIL plugin %s, keys missing: %s" % ["loaded" if api != null else "missing", KEYS.filter(func(key): return keys.get(key, "") == "")])
		return 1
	var one := service()
	if not one.start():
		print("ONLINE FAIL the library refuses to start with these keys")
		return 1
	print("ONLINE ok library started")
	var why := await one.sign_in()
	print("ONLINE %s sign-in%s" % ["ok" if why == "" else "FAIL", "" if why == "" else ": " + why + one.said])
	if why != "": return 2
	var room := one.host(new_code())
	while room.state == Link.OPENING: await one.get_tree().process_frame
	print("ONLINE %s room%s" % ["ok" if room.state == Link.OPEN else "FAIL", "" if room.state == Link.OPEN else ": " + room.problem + one.said])
	if room.state != Link.OPEN: return 2
	# A new room takes a moment to appear on the list.
	for i in 5:
		await one.get_tree().create_timer(2.0).timeout
		why = (await one.find_owner(room.code))[0]
		if why == "same_computer": break
	print("ONLINE %s search%s" % ["ok" if why == "same_computer" else "FAIL", "" if why == "same_computer" else ": " + why + one.said])
	return 0 if why == "same_computer" else 2
