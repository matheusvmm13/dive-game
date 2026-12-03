extends GutTest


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
