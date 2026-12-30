extends SceneTree
## Both languages have the same tables, the same blanks to fill in and only letters that the fonts can draw.
## Godot --headless --path . -s res://game/tests/words_test.gd
var bad := 0
var letters := {}
func expect(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("FAIL  ", what)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	# Without it an exported game breaks lines at hard spaces.
	expect(ProjectSettings.get_setting("internationalization/locale/include_text_server_data"), "the rules for line breaks are exported")
	for name in ["words", "story"]:
		var cs: Dictionary = (load("res://game/core/%s_cs.gd" % name) as Script).get_script_constant_map()
		var en: Dictionary = (load("res://game/core/%s_en.gd" % name) as Script).get_script_constant_map()
		alike(cs, en, name)
		collect(en, false)
		collect(cs, false)
		# Whoever changes the language gets every table of it.
		var read: Script = load("res://game/core/%s.gd" % name)
		for language in ["en", "cs"]:
			Words.talk(language)
			for key in cs: expect(read.get(key) == (en if language == "en" else cs)[key], "%s.%s speaks %s" % [name, key, language])
	for kind in ["body", "bold", "head", "title", "latin"]:
		for letter in letters: expect(Ui.font(kind).has_char(letter), "%s has no %s" % [kind, char(letter)])
	print("WORDS ", "PASS" if bad == 0 else "FAILED %d" % bad)
	quit(mini(bad, 1))
func blanks(line: String) -> Array: return RegEx.create_from_string("%[ds%]").search_all(line).map(func(m): return m.get_string()) if "%d" in line or "%s" in line else []
func collect(one: Variant, _deep: bool) -> void:
	if one is String: for i in one.length(): letters[one.unicode_at(i)] = true
	elif one is Array: for part in one: collect(part, true)
	elif one is Dictionary: for key in one: collect(one[key], true)
func alike(a: Variant, b: Variant, where: String) -> void:
	if typeof(a) != typeof(b):
		expect(false, where + " is of another kind")
		return
	if a is Dictionary:
		expect(a.keys() == b.keys(), "%s: %s / %s" % [where, a.keys().filter(func(k): return not b.has(k)), b.keys().filter(func(k): return not a.has(k))])
		for key in a: if b.has(key): alike(a[key], b[key], "%s.%s" % [where, key])
	elif a is Array:
		# Of jokes and shouts there may be more in one language than in the other.
		if not (where.contains("QUIPS") or where.contains("SHOUTS") or where.contains("COMPUTER")):
			expect(a.size() == b.size(), "%s has %d and %d" % [where, a.size(), b.size()])
			for i in mini(a.size(), b.size()): alike(a[i], b[i], "%s[%d]" % [where, i])
	elif a is String:
		expect(blanks(a) == blanks(b), where + " has other blanks")
		expect((a == "") == (b == ""), where + " is empty in one language")
	else: expect(a == b, where + " differs")
