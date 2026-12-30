class_name Saved
## Matches that are not over yet: one free match, one mission and one hosted for friends, so that a quick duel never costs anybody their campaign.
## Written after everything anybody does. The first four bytes are a fingerprint of the rest; whatever does not match it was never saved.

const MATCH := "zapas"
const MISSION := "mise"
const TABLE := "stul"        # the host's copy of a network match

static func path(slot: String) -> String: return "user://%s%s.dat" % ["test_%d_" % OS.get_process_id() if OS.has_environment("SEABORGS_TEST") else "", slot]

## `data` is plain; the battle goes in as it is.
static func write(slot: String, battle: Battle, data: Dictionary) -> void:
	var all := data.duplicate()
	all.battle = battle.pack()
	var bytes := var_to_bytes(all)
	var file := FileAccess.open(path(slot) + Store.ASIDE, FileAccess.WRITE)
	if file == null: return
	file.store_32(hash(bytes))
	var done := file.store_buffer(bytes)
	file.close()
	if done: DirAccess.rename_absolute(path(slot) + Store.ASIDE, path(slot))

## The same with a real battle inside, or an empty dictionary when there is nothing to go on with.
static func read(slot: String) -> Dictionary:
	for one in [path(slot) + Store.ASIDE, path(slot)]:      # one aside that is whole is newer, see Store.read()
		if not FileAccess.file_exists(one): continue
		var all := FileAccess.get_file_as_bytes(one)
		if all.size() < 8 or all.decode_u32(0) != hash(all.slice(4)): continue
		var data = bytes_to_var(all.slice(4))
		if not data is Dictionary or not sound(data): continue
		data.battle = Battle.unpack(data.battle)
		if data.battle != null and Link.numbers(data.drivers, data.battle.teams, -2, 2): return data
	return {}

static func drop(slot: String) -> void:
	for one in [path(slot), path(slot) + Store.ASIDE]:
		if FileAccess.file_exists(one): DirAccess.remove_absolute(one)

## The fingerprint says that the file is whole; this says that this version of the game still understands it.
static func sound(data: Dictionary) -> bool:
	if not data.get("battle") is Dictionary or not data.get("drivers") is Array or not data.get("scenery") is int: return false
	if data.has("mission"): return data.mission is String and Campaign.MISSIONS.has(data.mission) and data.get("fit") is Array
	if not Link.whole(data.get("card"), 0, Defs.CARDS.size() - 1) or not data.get("first") is int or not data.get("biome") in Defs.BIOMES: return false
	for key in ["seats", "crews", "worn"]: if not data.get(key) is Array: return false
	if data.has("tickets"):
		if not data.tickets is Dictionary or not data.tickets.keys().all(func(k): return Link.whole(k, 1, Link.MOST)) or not data.tickets.values().all(func(t): return t is String): return false
		for key in ["owners", "homes"]: if not Link.numbers(data.get(key), data.drivers.size(), 0, Link.MOST): return false
	return data.worn.size() == 2 and data.worn.all(Ui.fair_flags)
