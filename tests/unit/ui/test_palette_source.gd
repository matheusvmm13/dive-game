extends GutTest

## The palette file that ships with the game equals the ART_BIBLE tables (the export
## leaves docs/ out, so the game cannot read the doc).

const BIBLE := "res://docs/ART_BIBLE.md"


func _section(text: String, heading: String) -> String:
	var start := text.find(heading)
	var next := text.find("\n### ", start + heading.length())
	return text.substr(start, next - start if next > 0 else -1)


func test_palette_file_matches_art_bible_table() -> void:
	var text := FileAccess.get_file_as_string(BIBLE)
	var pattern := RegEx.new()
	pattern.compile("\\|\\s*([a-z0-9-]+)\\s*\\|\\s*`#([0-9A-Fa-f]{6})`")
	var names := PackedStringArray()
	var hexes := PackedStringArray()
	for line in _section(text, "### 2.1 ").split("\n"):
		var match := pattern.search(line)
		if match:
			names.append(match.get_string(1))
			hexes.append("#" + match.get_string(2).to_lower())
	assert_eq(names.size(), 16, "the doc lists 16 colours")
	var shipped: Array = (load(Palette.SOURCE) as JSON).data["colours"]
	assert_eq(shipped.size(), names.size())
	for index in mini(shipped.size(), names.size()):
		assert_eq(shipped[index]["name"], names[index])
		assert_eq(shipped[index]["hex"], hexes[index], "colour %s" % names[index])
	assert_eq(Palette.hexes(), hexes)


func test_palette_file_text_pairs_match_art_bible() -> void:
	var text := FileAccess.get_file_as_string(BIBLE)
	var pattern := RegEx.new()
	pattern.compile("`([a-z0-9-]+)`")
	var known := PackedStringArray()
	for entry in (load(Palette.SOURCE) as JSON).data["colours"]:
		known.append(entry["name"])
	var expected: Array = []
	for line in _section(text, "### 2.4 ").split("\n"):
		if line.contains("large text") or not line.begins_with("|") or line.contains(":---") or line.contains("Text"):
			continue
		var found: Array = []
		for match in pattern.search_all(line):
			found.append(match.get_string(1))
		if found.size() >= 2 and known.has(found[0]) and known.has(found[1]):
			expected.append([found[0], found[1]])
	assert_eq((load(Palette.SOURCE) as JSON).data["text_pairs"], expected)
	assert_eq(Palette.text_pairs().size(), expected.size())
