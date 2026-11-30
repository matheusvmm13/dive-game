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
