class_name Palette
extends RefCounted
## The 16 colours and the text pairs of docs/ART_BIBLE.md, read from `palette.json`.

const SOURCE := "res://src/ui/theme/palette.json"

static var _hex: Dictionary = {}
static var _pairs: Array = []


static func colours() -> Array[Color]:
	var out: Array[Color] = []
	for hex in hexes():
		out.append(Color.html(hex))
	return out


static func hexes() -> PackedStringArray:
	var found := PackedStringArray()
	for name in _names_in_order():
		found.append(_table()[name])
	return found


static func colour(name: String) -> Color:
	var hex: String = _table()[name]
	return Color.html(hex)


static func text_pairs() -> Array:
	if _pairs.is_empty():
		_pairs = _read_pairs()
	return _pairs


static func token(which: String) -> Color:
	match which:
		"INK":
			return colour("parchment")
		"DIM":
			return colour("sage")
		"PANEL":
			return colour("deep")
		"PANEL_EDGE":
			return colour("trench")
		"GOOD":
			return colour("current")
		"WARN":
			return colour("amber")
		"BAD":
			return colour("brass")
		"GOLD":
			return colour("gold")
		"BRASS_LIGHT":
			return colour("gold")
		"BRASS":
			return colour("brass")
		"BRASS_DARK":
			return colour("bronze")
		"BRASS_SHADOW":
			return colour("ink-plum")
		"VERDIGRIS":
			return colour("kelp-teal")
		"PARCHMENT":
			return colour("parchment")
		"PARCHMENT_DARK":
			return colour("sage")
		"PARCHMENT_STAIN":
			return colour("brass")
		"PARCHMENT_INK":
			return colour("oxblood")
		"GLASS":
			return colour("ink")
		"ACTIVE_FILL":
			return colour("kelp")
		_:
			return colour(which)


static func dot_colours() -> Dictionary:
	return {
		1: colour("current"),
		2: colour("sage"),
		3: colour("amber"),
		4: colour("gold"),
		5: colour("parchment"),
	}


static func _table() -> Dictionary:
	if _hex.is_empty():
		for entry in _data().get("colours", []):
			_hex[entry["name"]] = entry["hex"]
	return _hex


static func _names_in_order() -> PackedStringArray:
	var found := PackedStringArray()
	for entry in _data().get("colours", []):
		found.append(entry["name"])
	return found


static func _read_pairs() -> Array:
	var pairs: Array = []
	for pair in _data().get("text_pairs", []):
		pairs.append([colour(pair[0]), colour(pair[1]), "%s on %s" % [pair[0], pair[1]]])
	return pairs


## `palette.json` is a copy of the ART_BIBLE section 2.1 table and the section 2.4 pairs.
## It ships with the game (the export leaves `docs/` out); a test keeps it equal to the doc.
static func _data() -> Dictionary:
	var file := load(SOURCE) as JSON
	return file.data if file != null else {}


## WCAG contrast ratio of two colours (1 to 21).
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var lin := c.srgb_to_linear()
	return lin.r * 0.2126 + lin.g * 0.7152 + lin.b * 0.0722
