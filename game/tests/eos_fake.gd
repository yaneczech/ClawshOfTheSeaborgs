extends RefCounted
## Stands in for the plugin of Epic Online Services, so that the way over the internet can be tried without Epic and without keys.
## The rooms are small files in a folder that all the running games share, the lines are ENet on this computer.
## FAKE_EOS=<folder> switches it on; `plug()` puts it in place of the real one.

signal connect_interface_auth_expiration(data: Dictionary)
signal connect_interface_login_status_changed(data: Dictionary)
signal lobby_interface_lobby_member_status_received(data: Dictionary)

class World:
	static var folder := ""
	static var offline := false    # the internet has gone away
static var asked := PackedStringArray()   # what the game wanted from Epic, in order
var me := "user%d" % OS.get_process_id()
var known := false
var on := false

## An answer that comes a moment later, as from far away.
class Request extends RefCounted:
	signal completed(result: Dictionary)
	var result := {}
	var done := false
	func is_done() -> bool: return done
	func get_result() -> Dictionary: return result
	static func with(what: Dictionary) -> Request:
		var one := Request.new()
		one.result = what
		one.later()
		return one
	func later() -> void:
		await (Engine.get_main_loop() as SceneTree).create_timer(0.05).timeout
		done = true
		completed.emit(result)

class Change extends RefCounted:
	var id := ""
	var all := {}
	func add_attribute(o: Object) -> int:
		if not o.get("key") is String or not o.get("value") is String or o.get("value_type") != 3 or o.get("visibility") != 0: return 10
		all[o.get("key")] = o.get("value")
		return 0

class Details extends RefCounted:
	var owner := ""
	func get_lobby_owner(_o: Object) -> String: return owner

class Search extends RefCounted:
	var key := ""
	var value := ""
	var found: Array[String] = []
	func set_parameter(o: Object) -> int:
		if o.get("value_type") != 3 or o.get("comparison_op") != 0: return 10
		key = o.get("key")
		value = o.get("value")
		return 0
	func find(o: Object) -> Object:
		if World.offline or o.get("local_user_id") == "": return Request.with({"result_code": 1})
		for file in DirAccess.get_files_at(World.folder):
			if not file.ends_with(".room"): continue
			var room = str_to_var(FileAccess.get_file_as_string(World.folder.path_join(file)))
			if room is Dictionary and room.get(key) == value: found.append(room.owner)
		return Request.with({"result_code": 0 if not found.is_empty() else 18})
	func get_search_result_count(_o: Object) -> int: return found.size()
	func copy_search_result_by_index(o: Object) -> Dictionary:
		var one := Details.new()
		one.owner = found[o.get("lobby_index")]
		return {"result_code": 0, "lobby_details": one}

## A line with the limits of the real one.
class Peer extends RefCounted:
	signal peer_connected(id: int)
	signal peer_disconnected(id: int)
	var inner := ENetMultiplayerPeer.new()
	var file := ""
	func _init() -> void:
		inner.peer_connected.connect(func(id): peer_connected.emit(id))
		inner.peer_disconnected.connect(func(id): peer_disconnected.emit(id))
	static func fair(socket: String) -> bool:
		var plain := RegEx.create_from_string("^[A-Za-z0-9_\\- +=.]{1,32}$")
		return plain.search(socket) != null
	func set_auto_accept_connection_requests(_yes: bool) -> void: pass
	func create_server(socket: String) -> int:
		if not fair(socket): return ERR_INVALID_PARAMETER
		for i in 40:
			var port := randi_range(30000, 39000)
			if inner.create_server(port, 32) != OK: continue
			file = World.folder.path_join(socket + ".line")
			var out := FileAccess.open(file, FileAccess.WRITE)
			out.store_string(str(port))
			return OK
		return ERR_CANT_CREATE
	func create_client(socket: String, owner: String) -> int:
		if not fair(socket) or owner == "": return ERR_INVALID_PARAMETER
		var port := FileAccess.get_file_as_string(World.folder.path_join(socket + ".line")).to_int()
		return inner.create_client("127.0.0.1", port if port > 0 else 9)
	func poll() -> void: if inner.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED: inner.poll()
	func get_connection_status() -> int: return inner.get_connection_status()
	func get_available_packet_count() -> int: return inner.get_available_packet_count()
	func get_packet_peer() -> int: return inner.get_packet_peer()
	func get_packet() -> PackedByteArray: return inner.get_packet()
	func set_target_peer(id: int) -> void: inner.set_target_peer(id)
	func set_transfer_mode(mode: int) -> void: inner.set_transfer_mode(mode)
	func put_packet(bytes: PackedByteArray) -> int: return ERR_OUT_OF_MEMORY if bytes.size() > 1170 - 8 else inner.put_packet(bytes)
	func disconnect_peer(id: int) -> void: inner.disconnect_peer(id)
	func close() -> void: inner.close()

static func plug() -> RefCounted:
	World.folder = OS.get_environment("FAKE_EOS")
	if World.folder == "": return null
	DirAccess.make_dir_recursive_absolute(World.folder)
	var one: RefCounted = load("res://game/tests/eos_fake.gd").new()
	Online.api = one
	Online.looked = true
	for key in Online.KEYS: Online.keys[key] = "made-up"
	Online.make_peer = func() -> Object: return Peer.new()
	return one

func note(what: String) -> void: asked.append(what)
func off() -> Request: return Request.with({"result_code": 1})
func platform_interface_is_initialized() -> bool: return on
func platform_interface_initialize(o: Object) -> int:
	if str(o.get("product_name")) == "" or str(o.get("product_version")) == "": return 10
	on = true
	return 0
func platform_interface_create(o: Object) -> bool: return on and Online.KEYS.all(func(k): return str(o.get(k)) != "")
func platform_interface_release() -> void: note("release")
func platform_interface_shutdown() -> int:
	on = false
	return 0
func tick() -> void: pass

func connect_interface_create_device_id(_o: Object) -> Object:
	note("device")
	return off() if World.offline else Request.with({"result_code": 24 if known else 0})
func connect_interface_login(o: Object) -> Object:
	note("login")
	if World.offline: return off()
	if o.get("credentials").get("type") != 10 or str(o.get("user_login_info").get("display_name")) == "": return Request.with({"result_code": 10})
	return Request.with({"result_code": 0, "local_user_id": me} if known else {"result_code": 3, "continuance_token": self})
func connect_interface_create_user(o: Object) -> Object:
	note("user")
	known = o.get("continuance_token") == self
	return Request.with({"result_code": 0 if known else 10, "local_user_id": me})

func file(id: String) -> String: return World.folder.path_join(id + ".room")
func lobby_interface_create_lobby(o: Object) -> Object:
	note("open")
	if World.offline: return off()
	if o.get("local_user_id") != me or o.get("bucket_id") == "" or o.get("max_lobby_members") < 1 or o.get("enable_rtc_room"): return Request.with({"result_code": 10})
	var id := "%s_%d" % [me, Time.get_ticks_usec()]
	FileAccess.open(file(id), FileAccess.WRITE).store_string(var_to_str({"owner": me}))
	return Request.with({"result_code": 0, "lobby_id": id})
func lobby_interface_update_lobby_modification(o: Object) -> Dictionary:
	var change := Change.new()
	change.id = o.get("lobby_id")
	return {"result_code": 0, "lobby_modification": change}
func lobby_interface_update_lobby(o: Object) -> Object:
	if World.offline: return off()
	var change: Change = o.get("lobby_modification")
	var all := {"owner": me}
	all.merge(change.all)
	FileAccess.open(file(change.id), FileAccess.WRITE).store_string(var_to_str(all))
	return Request.with({"result_code": 0, "lobby_id": change.id})
func lobby_interface_destroy_lobby(o: Object) -> Object:
	note("close")
	DirAccess.remove_absolute(file(o.get("lobby_id")))
	return Request.with({"result_code": 0})
func lobby_interface_create_lobby_search(_o: Object) -> Dictionary: return {"result_code": 0, "lobby_search": Search.new()}
