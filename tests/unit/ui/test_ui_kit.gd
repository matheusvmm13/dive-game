extends GutTest


func test_the_pixel_fonts_load_and_are_crisp():
	for tier in [UiKit.SMALL, UiKit.MEDIUM, UiKit.LARGE]:
		var font := UiKit.font_for(tier)
		assert_not_null(font)
		assert_eq(font.antialiasing, TextServer.FONT_ANTIALIASING_NONE, "no smoothing on pixel type")
		assert_eq(font.subpixel_positioning, TextServer.SUBPIXEL_POSITIONING_DISABLED)


func test_sizes_snap_to_the_pixel_grid_of_the_fonts():
	assert_eq(UiKit.snap_size(7), 8)
	assert_eq(UiKit.snap_size(8), 8)
	assert_eq(UiKit.snap_size(10), 8)
	assert_eq(UiKit.snap_size(12), 16)
	assert_eq(UiKit.snap_size(20), 16)


func test_text_has_a_width_that_grows_with_its_length_and_size():
	assert_gt(UiKit.text_width("DIVE", 8), 0.0)
	assert_gt(UiKit.text_width("DIVE 1/3", 8), UiKit.text_width("DIVE", 8))
	assert_gt(UiKit.text_width("DIVE", 16), UiKit.text_width("DIVE", 8))


func test_wrapping_breaks_on_words_and_keeps_every_line_inside_the_width():
	var text := "Slot position = Action Power. Tap Propellers (3) to dive 3 tiles down."
	var lines := UiKit.wrap_lines(text, 8, 120.0)
	assert_gt(lines.size(), 1)
	for line in lines:
		assert_lte(UiKit.text_width(line, 8), 120.0, line)
	assert_eq(" ".join(lines), text)


func test_a_short_text_stays_on_one_line_and_an_empty_one_has_none():
	assert_eq(UiKit.wrap_lines("SHORT", 8, 200.0), PackedStringArray(["SHORT"]))
	assert_eq(UiKit.wrap_lines("", 8, 200.0).size(), 0)


func test_a_word_longer_than_the_width_is_not_dropped():
	var lines := UiKit.wrap_lines("SUPERCALIFRAGILISTIC", 8, 30.0)
	assert_eq(lines.size(), 1)


func test_every_prompt_fits_the_panel_in_the_pixel_font():
	var max_lines := int((UiMetrics.PROMPT.size.y - 18.0) / UiKit.line_height(8))
	for step in TutorialCoach.TEXT:
		var lines := UiKit.wrap_lines(TutorialCoach.TEXT[step], 8, UiMetrics.PROMPT.size.x - 14.0)
		assert_lte(lines.size(), maxi(max_lines, 3), "step %d" % step)


func test_the_hazard_tooltips_fit_their_panel():
	var room := int((UiMetrics.TOOLTIP.size.y - 6.0) / UiKit.line_height(8))
	for text in [HazardTooltips.CORAL_TEXT, HazardTooltips.CURRENT_TEXT]:
		assert_lte(UiKit.wrap_lines(text, 8, UiMetrics.TOOLTIP.size.x - 12.0).size(), room)


# --- sans-serif numbers ---------------------------------------------------------------------

func test_the_number_font_is_a_sans_serif_that_loads():
	var font := UiKit.number_font()
	assert_not_null(font)
	assert_true(font.get_font_name().to_lower().contains("atkinson"))


func test_numbers_have_a_width_that_grows_with_length_and_size():
	assert_gt(UiKit.number_width("24", 12), 0.0)
	assert_gt(UiKit.number_width("24/25", 12), UiKit.number_width("24", 12))
	assert_gt(UiKit.number_width("24", 16), UiKit.number_width("24", 12))


func test_every_digit_is_the_same_width_so_a_counting_gauge_does_not_jitter():
	var widths := {}
	for digit in "0123456789":
		widths[snappedf(UiKit.number_width(digit, 12), 0.01)] = true
	assert_lte(widths.size(), 2, "digits share (almost) one advance")


# --- contrast -----------------------------------------------------------------------------------

func test_contrast_follows_the_wcag_formula():
	assert_almost_eq(UiKit.contrast(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_almost_eq(UiKit.contrast(Color.WHITE, Color.BLACK), 21.0, 0.01)
	assert_almost_eq(UiKit.contrast(Color.WHITE, Color.WHITE), 1.0, 0.01)


func test_req_ui_014_one_pair_list_meets_wcag_aa() -> void:
	assert_eq(Palette.hexes().size(), 16)
	assert_eq(UiKit.INK.r8, Palette.token("INK").r8)
	assert_eq(UiKit.GLASS.r8, Palette.token("GLASS").r8)
	assert_eq(UiKit.PARCHMENT_INK.r8, Palette.token("PARCHMENT_INK").r8)
	assert_eq(UiKit.BAD.r8, Palette.token("BAD").r8)
	assert_gt(Palette.text_pairs().size(), 8)
	for pair in Palette.text_pairs():
		assert_gte(UiKit.contrast(pair[0], pair[1]), 4.5, pair[2])
	var theme := load("res://src/ui/theme/main_theme.tres") as Theme
	assert_not_null(theme)
	var allowed := {}
	for colour in Palette.colours():
		allowed[_key(colour)] = true
	for type_name in theme.get_color_type_list():
		for colour_name in theme.get_color_list(type_name):
			var colour: Color = theme.get_color(colour_name, type_name)
			assert_true(allowed.has(_key(colour)), "%s/%s is not a palette colour" % [type_name, colour_name])


func _key(colour: Color) -> String:
	return "%d,%d,%d" % [roundi(colour.r8), roundi(colour.g8), roundi(colour.b8)]


func test_every_text_and_number_colour_pair_the_brass_ui_uses_reads_at_wcag_aa():
	assert_gt(UiKit.TEXT_PAIRS.size(), 8)
	for pair in UiKit.TEXT_PAIRS:
		assert_gte(UiKit.contrast(pair[0], pair[1]), 4.5, pair[2])


func test_the_brass_and_parchment_palette_is_warm_not_the_old_blue_grey():
	for colour in [UiKit.BRASS, UiKit.BRASS_LIGHT, UiKit.PARCHMENT, UiKit.PARCHMENT_DARK]:
		assert_gt(colour.r, colour.b, "warm: more red than blue")
	assert_gt(UiKit.PARCHMENT.get_luminance(), UiKit.PARCHMENT_INK.get_luminance() * 5.0)


func test_card_header_bands_carry_cream_text():
	for id in UiKit.CARD_COLOURS:
		var band: Color = UiKit.CARD_COLOURS[id].darkened(CardArt.BAND_DARKEN)
		assert_gte(UiKit.contrast(UiKit.INK, band), 4.5, "%s card header" % id)
