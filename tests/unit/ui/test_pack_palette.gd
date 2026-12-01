extends GutTest

func test_the_named_keys_are_the_hexes_read_from_the_pack_pixels():
	assert_eq(PackPalette.ABYSS, Color("#002a3e"))
	assert_eq(PackPalette.WATER, Color("#056592"))
	assert_eq(PackPalette.SAND, Color("#9a7557"))
	assert_eq(PackPalette.ACCENT, Color("#19bbfb"))
	assert_eq(PackPalette.DANGER, Color("#d14446"))


func test_every_key_is_listed_with_the_pack_image_it_came_from():
	for key in PackPalette.keys():
		assert_true(PackPalette.SOURCES.has(key), "%s has a source" % key)
	assert_eq(PackPalette.SOURCES.size(), PackPalette.keys().size())


func test_each_hex_really_occurs_in_its_source_png():
	for key in PackPalette.keys():
		var source: String = PackPalette.SOURCES[key]
		assert_true(PackArt.SHEETS.has(source), "%s names a PackArt sheet" % key)
		var image := Image.load_from_file(ProjectSettings.globalize_path(PackArt.root + PackArt.SHEETS[source][0]))
		assert_not_null(image, "%s opens" % source)
		if image == null:
			continue
		var wanted: Color = PackPalette.colour(key)
		var found := false
		for y in image.get_height():
			for x in image.get_width():
				var pixel := image.get_pixel(x, y)
				if pixel.a > 0.99 and pixel.to_html(false) == wanted.to_html(false):
					found = true
					break
			if found:
				break
		assert_true(found, "%s (%s) occurs in %s" % [key, wanted.to_html(false), source])


func test_the_abyss_is_the_darkest_pack_blue():
	for water in [PackPalette.DEEP, PackPalette.WATER, PackPalette.SURFACE, PackPalette.TWILIGHT]:
		assert_lt(PackPalette.ABYSS.get_luminance(), water.get_luminance())
	assert_gt(PackPalette.ABYSS.b, PackPalette.ABYSS.r, "it is blue")


func test_the_depth_ramp_only_gets_darker_going_down():
	var previous := 2.0
	for step in PackPalette.DEPTH_RAMP:
		assert_lte(step.get_luminance(), previous + 0.0001)
		previous = step.get_luminance()
	assert_eq(PackPalette.DEPTH_RAMP[-1], PackPalette.ABYSS)


func test_light_text_on_every_chrome_fill_clears_wcag_aa():
	for pair in PackPalette.TEXT_PAIRS:
		assert_gte(UiKit.contrast(pair[0], pair[1]), 4.5, pair[2])


func test_the_danger_and_accent_are_far_apart_in_hue():
	assert_gt(absf(PackPalette.DANGER.h - PackPalette.ACCENT.h), 0.3)


func test_card_accents_cover_every_belt_card_and_white_text_reads_on_their_bands():
	for id in [ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS]:
		assert_true(PackPalette.CARD_ACCENTS.has(id), id)
		assert_gte(UiKit.contrast(PackPalette.WHITE, ConveyorPainter.band_colour(id)), 4.5, "%s header band" % id)
