class_name Updates
extends HTTPRequest
## Asks GitHub once per start whether a newer version is out. It only says so: nothing is downloaded or installed.
## Sends nothing about the player or the computer, and can be switched off.

const FEED := "https://api.github.com/repos/yaneczech/ClawshOfTheSeaborgs/releases/latest"
const PAGE := "https://github.com/yaneczech/ClawshOfTheSeaborgs/releases/latest"      # never an address from the answer
static var store := OS.has_feature("store")      # the game from Microsoft Store is renewed by the store and must not send anyone elsewhere
static var fresh := ""       # the newer version, "" if there is none or nobody knows

func ask() -> void:
	timeout = 10.0
	body_size_limit = 1 << 20
	request_completed.connect(func(result: int, code: int, _headers, body: PackedByteArray):
		if result == RESULT_SUCCESS and code == 200: hear(body.get_string_from_utf8())
		queue_free())
	# Without a connection the game simply says nothing.
	if request(FEED, ["Accept: application/vnd.github+json"]) != OK: queue_free()

static func hear(answer: String, mine := current()) -> void:
	var json := JSON.new()
	if json.parse(answer) != OK or not json.data is Dictionary: return
	var tag = json.data.get("tag_name")
	fresh = tag.trim_prefix("v") if tag is String and newer(tag, mine) else ""

static func current() -> String: return ProjectSettings.get_setting("application/config/version")

## [1, 10] for "v1.10"; empty for anything that is not a version.
static func numbers(version: String) -> Array:
	var bits := version.trim_prefix("v").split(".")
	if bits.size() > 4 or not Array(bits).all(func(bit): return bit.length() in range(1, 6) and bit.is_valid_int() and int(bit) >= 0 and not bit.begins_with("+")): return []
	return Array(bits).map(func(bit): return int(bit))

static func newer(one: String, other: String) -> bool:
	var a := numbers(one)
	var b := numbers(other)
	if a.is_empty() or b.is_empty(): return false
	for i in 4:
		var x: int = a[i] if i < a.size() else 0
		var y: int = b[i] if i < b.size() else 0
		if x != y: return x > y
	return false
