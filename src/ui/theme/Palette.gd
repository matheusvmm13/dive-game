class_name Palette
extends RefCounted
## The 16 colours and the text pairs of docs/ART_BIBLE.md. This file does not list them.

const BIBLE := "res://docs/ART_BIBLE.md"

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
	if not _hex.is_empty():
		return _hex
	var text := FileAccess.get_file_as_string(BIBLE)
	var section := _section(text, "### 2.1 ")
	var pattern := RegEx.new()
	pattern.compile("\\|\\s*([a-z0-9-]+)\\s*\\|\\s*`#([0-9A-Fa-f]{6})`")
	for line in section.split("\n"):
		var match := pattern.search(line)
		if match:
			_hex[match.get_string(1)] = "#" + match.get_string(2).to_lower()
	return _hex


static func _names_in_order() -> PackedStringArray:
	var text := FileAccess.get_file_as_string(BIBLE)
	var section := _section(text, "### 2.1 ")
	var pattern := RegEx.new()
	pattern.compile("\\|\\s*([a-z0-9-]+)\\s*\\|\\s*`#([0-9A-Fa-f]{6})`")
	var found := PackedStringArray()
	for line in section.split("\n"):
		var match := pattern.search(line)
		if match:
			found.append(match.get_string(1))
	return found


static func _read_pairs() -> Array:
	var text := FileAccess.get_file_as_string(BIBLE)
	var section := _section(text, "### 2.4 ")
	var pattern := RegEx.new()
	pattern.compile("`([a-z0-9-]+)`")
	var pairs: Array = []
	for line in section.split("\n"):
		if line.contains("large text"):
			continue
		if not line.begins_with("|") or line.contains(":---") or line.contains("Text"):
			continue
		var names: PackedStringArray = []
		var from := 0
		while true:
			var match := pattern.search(line, from)
			if match == null:
				break
			names.append(match.get_string(1))
			from = match.get_end()
		if names.size() >= 2 and _table().has(names[0]) and _table().has(names[1]):
			pairs.append([colour(names[0]), colour(names[1]), "%s on %s" % [names[0], names[1]]])
	return pairs


static func _section(text: String, heading: String) -> String:
	var start := text.find(heading)
	if start < 0:
		return ""
	var next := text.find("\n### ", start + heading.length())
	if next < 0:
		return text.substr(start)
	return text.substr(start, next - start)


## WCAG contrast ratio of two colours (1 to 21).
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var lin := c.srgb_to_linear()
	return lin.r * 0.2126 + lin.g * 0.7152 + lin.b * 0.0722
