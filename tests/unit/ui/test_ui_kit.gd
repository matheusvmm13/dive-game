extends GutTest

## The contrast and palette checks of the UI theme. The drawn UiKit is gone: the
## colours come from Palette and main_theme.tres.


func test_contrast_follows_the_wcag_formula():
	assert_almost_eq(Palette.contrast(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_almost_eq(Palette.contrast(Color.WHITE, Color.BLACK), 21.0, 0.01)
	assert_almost_eq(Palette.contrast(Color.WHITE, Color.WHITE), 1.0, 0.01)


func test_req_ui_014_one_pair_list_meets_wcag_aa() -> void:
	assert_eq(Palette.hexes().size(), 16)
	assert_gt(Palette.text_pairs().size(), 8)
	for pair in Palette.text_pairs():
		assert_gte(Palette.contrast(pair[0], pair[1]), 4.5, pair[2])
	var theme := load("res://src/ui/theme/main_theme.tres") as Theme
	assert_not_null(theme)
	var allowed := {}
	for colour in Palette.colours():
		allowed[_key(colour)] = true
	for type_name in theme.get_color_type_list():
		for colour_name in theme.get_color_list(type_name):
			var colour: Color = theme.get_color(colour_name, type_name)
			assert_true(allowed.has(_key(colour)), "%s/%s is not a palette colour" % [type_name, colour_name])


func test_req_ui_019_contrast_tests_pass_in_final_gate() -> void:
	for pair in Palette.text_pairs():
		assert_gte(Palette.contrast(pair[0], pair[1]), 4.5, "WCAG AA: %s" % pair[2])
	for dots in range(1, 6):
		var badge := TileBadges.for_dots(dots)
		assert_gte(Palette.contrast(badge.colour, Palette.token("PARCHMENT_INK")), 3.0, "tier %d badge 3:1" % dots)


func test_the_brass_and_parchment_palette_is_warm_not_the_old_blue_grey():
	for name in ["brass", "gold", "parchment", "sage"]:
		var colour := Palette.colour(name)
		assert_gt(colour.r, colour.b, "%s is warm: more red than blue" % name)
	assert_gt(Palette.colour("parchment").get_luminance(), Palette.token("PARCHMENT_INK").get_luminance() * 5.0)


func test_the_pixel_fonts_load() -> void:
	for path in ["Silkscreen-Regular.ttf", "Silkscreen-Bold.ttf", "PressStart2P-Regular.ttf", "AtkinsonHyperlegible-Bold.ttf"]:
		var font := load("res://assets/fonts/%s" % path) as Font
		assert_not_null(font, path)
		assert_gt(font.get_string_size("DIVE 1/3", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0.0, path)


func _key(colour: Color) -> String:
	return "%d,%d,%d" % [roundi(colour.r8), roundi(colour.g8), roundi(colour.b8)]


## Every colour literal in a UI scene is a palette colour (or pure white/black for tints),
## every font size is at least 10 and no UI script holds a hex literal. The allow-list is empty.
func _ui_files(extension: String) -> PackedStringArray:
	var found := PackedStringArray()
	var stack: Array[String] = ["res://src/ui"]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(dir_path):
			stack.append(dir_path.path_join(sub))
		for file in DirAccess.get_files_at(dir_path):
			if file.ends_with(extension):
				found.append(dir_path.path_join(file))
	return found


func test_ui_scenes_use_palette_colours_only() -> void:
	var allowed := {}
	for colour in Palette.colours():
		allowed[_key(colour)] = true
	var pattern := RegEx.new()
	pattern.compile("Color\\(([0-9.\\-]+), ([0-9.\\-]+), ([0-9.\\-]+)(?:, [0-9.\\-]+)?\\)")
	for path in _ui_files(".tscn"):
		for match in pattern.search_all(FileAccess.get_file_as_string(path)):
			var colour := Color(float(match.get_string(1)), float(match.get_string(2)), float(match.get_string(3)))
			var neutral := colour == Color.WHITE or colour == Color.BLACK
			assert_true(neutral or _near_palette(colour), "%s: %s is not a palette colour" % [path, match.get_string()])


func test_no_ui_font_is_smaller_than_ten() -> void:
	var pattern := RegEx.new()
	pattern.compile("font_size[a-z_/\"]*[=, ]+([0-9]+)")
	for extension in [".tscn", ".tres", ".gd"]:
		for path in _ui_files(extension) + PackedStringArray(["res://src/ui/theme/main_theme.tres"]):
			for match in pattern.search_all(FileAccess.get_file_as_string(path)):
				assert_gte(int(match.get_string(1)), 10, "%s: %s" % [path, match.get_string()])


func test_no_ui_script_holds_a_hex_colour() -> void:
	for path in _ui_files(".gd"):
		assert_false(FileAccess.get_file_as_string(path).contains("Color(\"#"), path)


func _near_palette(colour: Color) -> bool:
	for known in Palette.colours():
		if absi(known.r8 - roundi(colour.r * 255.0)) <= 1 and absi(known.g8 - roundi(colour.g * 255.0)) <= 1 and absi(known.b8 - roundi(colour.b * 255.0)) <= 1:
			return true
	return false
