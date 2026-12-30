class_name Skins
## Other coats for the crustaceans. They change only the look, never the rules, and they travel with the crew: {"kind", "module", "skin"}.
## There are none yet. A new one is a line in `list` and, when it has a body of its own, a model next to the others:
##   "crab_gold": {"kind": "crab", "look": {"Bone": {"base": "f0b440", "metal": 0.8}}, "model": "crab_gold", "free": true}
## "look" says what to change in the materials of Coat; a model needs the same parts and markers as the usual one.
## A body of another shape also says what the tables of BorgActor and Coat say about the usual one: "scale", "claw" (yaw and roll) and "mark".
## Without "free" it has to be in `owned`, which a shop fills in one day.

static var list := {}
static var owned: Array = []

static func fits(skin: Variant, kind: String) -> bool: return skin is String and (skin == "" or list.has(skin) and list[skin].kind == kind)

## What the player here may put on this one; "" is the usual coat.
static func choice(kind: String) -> Array: return [""] + list.keys().filter(func(id): return list[id].kind == kind and (list[id].get("free", false) or id in owned))

static func model(kind: String, skin: String) -> String: return list.get(skin, {}).get("model", kind)

static func shape(skin: String, what: String, usual: Variant) -> Variant: return list.get(skin, {}).get(what, usual)

## The lacquer always stays in the colour of the team: everybody has to see at once whose it is.
static func tune(look: Dictionary, label: String, skin: String) -> void:
	var change: Dictionary = list.get(skin, {}).get("look", {}).get(label, {})
	for one in change: if label not in ["Paint", "Guard", "Lamp"] or one not in ["base", "second", "tip", "glow_color"]: look[one] = change[one]
