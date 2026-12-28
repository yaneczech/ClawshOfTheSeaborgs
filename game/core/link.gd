class_name Link
extends Node
## A game with friends over a home network or over a VPN that pretends to be one; there is no server of ours.
## One player hosts, the others connect to that address. Every computer plays the same rules from the same seed,
## so only what players do travels: the host passes it on to the rest.
## Whatever arrives is plain data and is checked before use: somebody else's computer is never trusted.

signal joined                      # guests: the host has let us in; host: the number of guests has changed
signal news(from: int, message: Dictionary)
signal left(who: int, meant: bool) # host: this guest is gone, on purpose or not
signal returned(who: int)          # host: somebody who was cut off is back in the middle of a match
signal ended(why: String)          # guest: the connection is over; a key of Words.NET

static var PORT := int(OS.get_environment("SEABORGS_PORT")) if OS.has_environment("SEABORGS_PORT") else 24816
const CALL := 24817                # guests shout here, hosts answer
const PROTOCOL := 9                # raise whenever the rules or the messages change
const MOST := 3                    # guests
const SILENCE := 40000             # ms without a word; loading a board takes a while
const HAIL := "CLAWSH?"
const CROWD := 12                 # lines at once, those who have not said a word yet included
const BACKLOG := 200               # moves nobody has seen yet; more than that is no game
const ROOM := 1 << 18              # bytes a message may take; a whole board needs a few thousand

class Peer:
	var id := 0
	var stream: StreamPeerTCP
	var packets := PacketPeerStream.new()
	var heard := 0
	var greeted := false
	func _init(new_stream: StreamPeerTCP) -> void:
		stream = new_stream
		packets.stream_peer = stream
		packets.input_buffer_max_size = ROOM
		packets.output_buffer_max_size = ROOM
		heard = Time.get_ticks_msec()

var hosting := false
var me := 0                        # the host is 0, guests are 1 to 3
var count := 0                     # how many guests there are
var open := false                  # may somebody still join?
var peers: Array[Peer] = []        # a guest has just one, the host
var inbox: Array[Dictionary] = []  # what others did and the board has not shown yet: {"from", "command", "sum"}
var found := {}                    # address -> when a host last answered from there
var server: TCPServer
var ear: PacketPeerUDP
var next_call := 0
var next_ping := 0
var waiting := false               # a guest on the way in
var ticket := ""                   # guest: proves at the door whose seat this was
var tickets := {}                  # host: id -> the ticket it was given

func host(port := PORT) -> bool:
	server = TCPServer.new()
	if server.listen(port) != OK:
		server = null
		return false
	hosting = true
	open = true
	me = 0
	ear = PacketPeerUDP.new()
	if ear.bind(CALL, "0.0.0.0") != OK: ear = null      # another game on this computer answers already
	return true

## "10.0.0.5", or with a port "10.0.0.5:24816". False when it cannot be an address.
func join(address: String) -> bool:
	var bits := address.strip_edges().split(":")
	var port := PORT if bits.size() < 2 else int(bits[1])
	if bits.size() > 2 or not bits[0].is_valid_ip_address() or port < 1 or port > 65535: return false
	hush()
	var stream := StreamPeerTCP.new()
	if stream.connect_to_host(bits[0], port) != OK: return false
	peers = [Peer.new(stream)]
	waiting = true
	return true

## Starts looking for hosts around. A VPN has to pass such calls on; where it does not, the address helps.
func search() -> void:
	hush()
	ear = PacketPeerUDP.new()
	if ear.bind(0, "0.0.0.0") != OK: ear = null
	else: ear.set_broadcast_enabled(true)
	next_call = 0

func hush() -> void:
	if ear != null: ear.close()
	ear = null
	found = {}

func close() -> void:
	for peer in peers: peer.stream.disconnect_from_host()
	peers.clear()
	if server != null: server.stop()
	server = null
	hush()
	inbox.clear()

func _exit_tree() -> void: close()

## Says goodbye and leaves; the words have to get out before the line is cut.
func part(why := "left") -> void:
	for peer in peers:
		if not peer.greeted: continue
		send(peer, {"t": "no", "why": why} if hosting else {"t": "bye"})
		cut_later(peer)
	peers.clear()

## To everybody but one: the host to its guests, a guest to the host.
func tell(message: Dictionary, but := -1) -> void:
	for peer in peers:
		if peer.id != but and peer.greeted: send(peer, message)

func send(peer: Peer, message: Dictionary) -> void:
	if peer.stream.get_status() == StreamPeerTCP.STATUS_CONNECTED: peer.packets.put_var(message, false)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if server != null:
		while server.is_connection_available():
			var peer := Peer.new(server.take_connection())
			peer.id = -1
			if peers.size() >= CROWD:
				peer.stream.disconnect_from_host()
				continue
			peer.stream.set_no_delay(true)
			peers.append(peer)
	if ear != null: listen_around(now)
	for peer in peers.duplicate():
		if peer not in peers: continue          # sent away by what somebody else said
		peer.stream.poll()
		match peer.stream.get_status():
			StreamPeerTCP.STATUS_CONNECTING:
				if now - peer.heard > 9000: lose(peer, "nobody")
				continue
			StreamPeerTCP.STATUS_CONNECTED: pass
			_:
				# What came before the line went dead still counts.
				read(peer, now)
				lose(peer, "nobody" if waiting else "lost")
				continue
		if waiting and not peer.greeted:
			peer.greeted = true
			peer.heard = now
			peer.stream.set_no_delay(true)
			send(peer, {"t": "hello", "protocol": PROTOCOL, "ticket": ticket})
		read(peer, now)
		if peer in peers and now - peer.heard > (SILENCE if peer.greeted else 6000): lose(peer, "lost")
	if now > next_ping:
		next_ping = now + 3000
		tell({"t": "ping"})

func read(peer: Peer, now: int) -> void:
	for turn in 64:
		if peer not in peers or peer.packets.get_available_packet_count() <= 0: return
		var message = peer.packets.get_var(false)
		if peer.packets.get_packet_error() != OK or not message is Dictionary or not message.get("t") is String:
			lose(peer, "fault")
			return
		peer.heard = now
		hear(peer, message)

func hear(peer: Peer, message: Dictionary) -> void:
	if hosting and not peer.greeted:
		if message.t != "hello": lose(peer, "fault")
		elif not message.get("protocol") is int or message.protocol != PROTOCOL: refuse(peer, "version")
		else:
			var shown = message.get("ticket")
			var known: int = tickets.find_key(shown) if shown is String and shown != "" and shown in tickets.values() else 0
			# The old line may not know yet that it is dead.
			for old in guests():
				if known == 0 or old.id != known: continue
				peers.erase(old)
				old.stream.disconnect_from_host()
			if known == 0 and not open: refuse(peer, "busy")
			elif guests().size() >= MOST: refuse(peer, "full")
			else:
				peer.id = known if known > 0 else range(1, MOST + 1).filter(func(n): return guests().all(func(g): return g.id != n))[0]
				peer.greeted = true
				if known == 0: tickets[peer.id] = Crypto.new().generate_random_bytes(16).hex_encode()
				send(peer, {"t": "welcome", "id": peer.id, "ticket": tickets[peer.id]})
				recount()
				if known > 0 and not open: returned.emit(known)
		return
	match message.t:
		"ping": pass
		"welcome":
			if hosting or not waiting or not message.get("id") is int: return
			me = clampi(message.id, 1, MOST)
			ticket = message.ticket if message.get("ticket") is String and message.ticket.length() <= 64 else ""
			waiting = false
			joined.emit()
		"no":
			if not hosting: lose(peer, message.why if message.get("why") in ["version", "busy", "full", "fault", "closed", "left"] else "lost")
		"bye": if hosting: lose(peer, "lost", true)
		"count":
			if not hosting and message.get("count") is int:
				count = clampi(message.count, 0, MOST)
				joined.emit()
		"do":
			if not message.get("command") is Dictionary or not message.get("sum") is int: return
			if inbox.size() >= BACKLOG:
				lose(peer, "fault")
				return
			inbox.append({"from": peer.id if hosting else -1, "command": message.command, "sum": message.sum})
			if hosting: tell(message, peer.id)
		_: news.emit(peer.id, message)

func guests() -> Array: return peers.filter(func(p): return p.greeted)

func recount() -> void:
	count = guests().size()
	tell({"t": "count", "count": count})
	joined.emit()

func refuse(peer: Peer, why: String) -> void:
	send(peer, {"t": "no", "why": why})
	peers.erase(peer)
	cut_later(peer)

func cut_later(peer: Peer) -> void:
	var stream := peer.stream
	get_tree().create_timer(1.0).timeout.connect(func(): stream.disconnect_from_host())

func lose(peer: Peer, why: String, meant := false) -> void:
	peers.erase(peer)
	peer.stream.disconnect_from_host()
	if not hosting:
		waiting = false
		ended.emit(why)
	elif peer.greeted:
		left.emit(peer.id, meant)
		recount()

# --- finding each other --------------------------------------------------------------------

func listen_around(now: int) -> void:
	for turn in 16:
		if ear.get_available_packet_count() <= 0: break
		var packet := ear.get_packet()
		var from := ear.get_packet_ip()
		var port := ear.get_packet_port()
		if packet.size() > 32: continue
		var words := packet.get_string_from_ascii()
		if hosting:
			if words == HAIL and open:
				ear.set_dest_address(from, port)
				ear.put_packet(("CLAWSH %d" % PROTOCOL).to_ascii_buffer())
		elif words == "CLAWSH %d" % PROTOCOL and from.is_valid_ip_address() and (found.has(from) or found.size() < 8): found[from] = now
	if hosting: return
	for address in found.keys(): if now - found[address] > 7000: found.erase(address)
	if now < next_call: return
	next_call = now + 1500
	for address in shouts():
		ear.set_dest_address(address, CALL)
		ear.put_packet(HAIL.to_ascii_buffer())

## Where to shout: every network this computer is in, the wide ones of VPNs included.
static func shouts() -> Array:
	var list := ["255.255.255.255", "127.0.0.1"]
	# Godot's interface list has no prefix lengths. Linux exposes the real
	# directly connected IPv4 routes, including /16 and other wider LANs.
	if OS.get_name() == "Linux" and FileAccess.file_exists("/proc/net/route"):
		# procfs reports a file size of zero even when it contains data.
		var route_text := ""
		var routes := FileAccess.open("/proc/net/route", FileAccess.READ)
		if routes != null:
			while not routes.eof_reached():
				route_text += routes.get_line() + "\n"
			routes.close()
		for address in linux_broadcasts(route_text):
			if address not in list: list.append(address)
	for one in addresses():
		var bits: PackedStringArray = one[0].split(".")
		var usual := "%s.%s.%s.255" % [bits[0], bits[1], bits[2]]
		if usual not in list: list.append(usual)
		if bits[0] in ["25", "26"]:
			var vpn := "%s.255.255.255" % bits[0]
			if vpn not in list: list.append(vpn)
	return list

static func linux_broadcasts(routes: String) -> Array[String]:
	var result: Array[String] = []
	for line in routes.split("\n", false):
		var columns := line.split("\t", false)
		if columns.size() < 8 or columns[0] == "Iface": continue
		if not [1, 2, 3, 7].all(func(index): return columns[index].strip_edges().is_valid_hex_number(false)): continue
		var destination := columns[1].strip_edges().hex_to_int()
		var gateway := columns[2].strip_edges().hex_to_int()
		var flags := columns[3].strip_edges().hex_to_int()
		var mask_bits := columns[7].strip_edges().hex_to_int()
		# Only active, on-link routes. Avoid the default route and point-to-point hosts.
		if gateway != 0 or not (flags & 1) or (flags & 2) or mask_bits in [0, 0xffffffff]: continue
		var broadcast := (destination | (~mask_bits & 0xffffffff)) & 0xffffffff
		# /proc/net/route lists these numbers in little-endian byte order.
		var address := "%d.%d.%d.%d" % [broadcast & 255, (broadcast >> 8) & 255, (broadcast >> 16) & 255, (broadcast >> 24) & 255]
		if kind_of(address) != "" and address not in result: result.append(address)
	return result

## Under which addresses others may reach this computer: [address, key of Words.NETS]. VPNs first.
static func addresses() -> Array:
	var list := []
	for card in IP.get_local_interfaces():
		var label := (str(card.get("friendly", "")) + " " + str(card.get("name", ""))).to_lower()
		for address in card.get("addresses", []):
			var kind := kind_of(address, label)
			if kind != "" and list.all(func(l): return l[0] != address): list.append([address, kind])
	list.sort_custom(func(a, b): return a[1] != "home" and b[1] == "home")
	return list

static func kind_of(address: String, label := "") -> String:
	if address.count(".") != 3 or ":" in address or address.begins_with("127.") or address.begins_with("169.254."): return ""
	label = label.to_lower()
	if "zerotier" in label or label.strip_edges().begins_with("zt") or label.strip_edges().begins_with("feth"): return "zerotier"
	var bits := address.split(".")
	if bits[0] == "25" or "hamachi" in label: return "hamachi"
	if bits[0] == "26" or "radmin" in label: return "radmin"
	if bits[0] == "100" and int(bits[1]) >= 64 and int(bits[1]) < 128: return "tailscale"
	return "home"

# --- is it what it should be? -----------------------------------------------------------------

## A crew as the mode allows it, from known animals and modules only.
static func fair_crew(crew: Variant, mode: String) -> bool:
	var plan: Dictionary = Defs.MODES[mode]
	if not crew is Array or crew.size() != plan.crew: return false
	var kinds := []
	for one in crew:
		if not one is Dictionary or not one.get("kind") is String or not one.get("module") is String: return false
		if not Defs.BORGS.has(one.kind) or not Defs.MODULES.has(one.module) or one.kind in kinds: return false
		kinds.append(one.kind)
		var spares: Variant = one.get("spares", [])
		if not spares is Array or spares.size() != plan.get("spares", 0) or not spares.all(func(s): return s is String and Defs.MODULES.has(s)): return false
		if one.size() != (3 if plan.has("spares") else 2): return false
	return true

static func whole(value: Variant, low: int, high: int) -> bool: return value is int and value >= low and value <= high

static func numbers(list: Variant, size: int, low: int, high: int) -> bool:
	return list is Array and list.size() == size and list.all(func(n): return whole(n, low, high))

## The table with crews: {"card", "biome", "crews", "drivers", "owners", "flags", "tones"}
static func fair_table(m: Dictionary) -> bool:
	if not whole(m.get("card"), 2, Defs.CARDS.size() - 1) or not m.get("biome") in Defs.BIOMES or not m.get("crews") is Array or not Ui.fair_flags(m.get("flags")) or not Ui.fair_flags(m.get("tones")): return false
	var mode: String = Defs.CARDS[m.card]
	var most: int = Defs.MODES[mode].most
	return m.crews.size() == most and m.crews.all(func(c): return fair_crew(c, mode)) and numbers(m.get("drivers"), most, -2, 2) and numbers(m.get("owners"), most, 0, MOST)

## The beginning of a match: {"card", "setup", "scenery", "drivers", "owners", "flags", "tones"}
static func fair_start(m: Dictionary) -> bool:
	if not whole(m.get("card"), 0, Defs.CARDS.size() - 1) or not m.get("setup") is Dictionary or not whole(m.get("scenery"), 1, 999999) or not Ui.fair_flags(m.get("flags")) or not Ui.fair_flags(m.get("tones")): return false
	var s: Dictionary = m.setup
	for key in s: if key not in ["seed", "game", "mode", "first", "crews", "biome"]: return false
	if not whole(s.get("seed"), 1, 999999) or not whole(s.get("game"), 0, 2) or s.get("mode") != Defs.CARDS[m.card] or s.game != mini(m.card, 2): return false
	var many := 2
	if s.game == 2:
		if not s.get("crews") is Array or not s.get("biome") in Defs.BIOMES: return false
		many = s.crews.size()
		if many < 2 or many > Defs.MODES[s.mode].most or not s.crews.all(func(c): return fair_crew(c, s.mode)): return false
	elif s.has("crews") or s.has("biome"): return false
	return whole(s.get("first"), 0, many - 1) and numbers(m.get("drivers"), many, -1, 2) and numbers(m.get("owners"), many, 0, MOST)

## A match in progress for somebody who comes back: the start without its setup, and everything on the board now.
static func fair_state(m: Dictionary) -> bool:
	return whole(m.get("card"), 0, Defs.CARDS.size() - 1) and whole(m.get("scenery"), 1, 999999) and Ui.fair_flags(m.get("flags")) and Ui.fair_flags(m.get("tones")) and m.get("board") is PackedByteArray

## Who plays for whom: {"drivers", "owners", "missing": team -> seconds left, 0 for as long as it takes}
static func fair_seats(m: Dictionary, teams: int) -> bool:
	if not numbers(m.get("drivers"), teams, -1, 2) or not numbers(m.get("owners"), teams, 0, MOST) or not m.get("missing") is Dictionary: return false
	return m.missing.keys().all(func(k): return whole(k, 0, teams - 1)) and m.missing.values().all(func(s): return whole(s, 0, 3600))

## Boards as they travel: what may still be taken back this turn, and the one that counts at the end.
static func wrap(boards: Array) -> PackedByteArray:
	return var_to_bytes(boards.map(func(b): return b.pack())).compress(FileAccess.COMPRESSION_DEFLATE)

## The same back, or an empty list when it is not what wrap() made.
static func unwrap(bytes: PackedByteArray) -> Array[Battle]:
	var boards: Array[Battle] = []
	var raw := bytes.decompress_dynamic(1 << 22, FileAccess.COMPRESSION_DEFLATE) if not bytes.is_empty() else bytes
	var list = bytes_to_var(raw) if raw.size() >= 8 else null
	if not list is Array or list.size() > 200: return boards
	for one in list:
		var board: Battle = Battle.unpack(one) if one is Dictionary else null
		if board == null: return [] as Array[Battle]
		boards.append(board)
	return boards

## Something a player may do right now with somebody of their own. Whether the rules allow it is up to the rules.
static func fair_command(c: Dictionary, battle: Battle) -> bool:
	if c.get("t") in ["end", "undo"]: return true
	if not c.get("t") in ["move", "swap", "attack"] or not c.get("id") is int: return false
	var unit := battle.by_id(c.id)
	if unit == null or not unit.alive or unit.team != battle.side or unit.is_charger(): return false
	match c.t:
		"move": return c.get("to") is Vector2i and battle.cells.has(c.to)
		"attack": return c.get("weapon") in Defs.WEAPONS and c.get("at") is Vector2i and battle.cells.has(c.at) and whole(c.get("turn"), -6, 6)
	return true
