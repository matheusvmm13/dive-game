class_name Palette
extends RefCounted
## The 16 colours of docs/ART_BIBLE.md section 2.1. This file does not list them.

const BIBLE := "res://docs/ART_BIBLE.md"


static func colours() -> Array[Color]:
	var hexes := hexes()
	var out: Array[Color] = []
	for hex in hexes:
		out.append(Color.html(hex))
	return out


static func hexes() -> PackedStringArray:
	var text := FileAccess.get_file_as_string(BIBLE)
	var section := _section(text, "### 2.1 ")
	var found := PackedStringArray()
	var pattern := RegEx.new()
	pattern.compile("\\|\\s*[a-z0-9-]+\\s*\\|\\s*`#([0-9A-Fa-f]{6})`")
	for line in section.split("\n"):
		var match := pattern.search(line)
		if match:
			found.append("#" + match.get_string(1).to_lower())
	return found


static func _section(text: String, heading: String) -> String:
	var start := text.find(heading)
	if start < 0:
		return ""
	var next := text.find("\n### ", start + heading.length())
	if next < 0:
		return text.substr(start)
	return text.substr(start, next - start)
