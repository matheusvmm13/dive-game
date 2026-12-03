extends GutTest


func test_req_art_001_sprite_native_size_and_scale() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
	assert_true(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"))
	assert_true(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel"))
	var source := FileAccess.get_file_as_string("res://src/ui/tutorial/AbyssBackdrop.gd")
	assert_eq(source.find("STRETCH_SCALE"), -1)
	var backdrop := (load("res://src/ui/tutorial/AbyssBackdrop.tscn") as PackedScene).instantiate()
	add_child(backdrop)
	for node in backdrop.find_children("*", "TextureRect", true, false):
		var rect := node as TextureRect
		assert_eq(rect.scale, Vector2.ONE, rect.name)
		assert_ne(rect.stretch_mode, TextureRect.STRETCH_SCALE, rect.name)
		assert_ne(rect.stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED, rect.name)
	backdrop.free()


func test_req_art_002_palette_lock_rejects_off_palette_pixel_and_partial_alpha() -> void:
	var hexes := Palette.hexes()
	assert_eq(hexes.size(), 16, "the bible table has 16 colours")
	assert_eq(hexes[0], "#111215")
	assert_eq(Palette.colours()[0], Color.html("#111215"))
	var output: Array = []
	var code := OS.execute(
		"python3",
		PackedStringArray(["-I", "scripts/art/palette_lock.py", "tests/fixtures/off_palette.png"]),
		output,
		true
	)
	assert_eq(code, 1, "an off-palette pixel fails the lock")
	var text := "\n".join(output)
	assert_string_contains(text, "pixel (0, 0) colour #ff00ff")
	assert_string_contains(text, "pixel (1, 0) colour #111215 alpha 128")
