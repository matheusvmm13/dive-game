extends GutTest

const WINDOWS := [
	Vector2(270, 480), Vector2(360, 640), Vector2(390, 844), Vector2(1080, 1920), Vector2(1080, 2340),
	Vector2(768, 1024), Vector2(1024, 768), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3440, 1440),
]


func test_the_playfield_is_a_centred_nine_by_sixteen_rect():
	for window in WINDOWS:
		var layout := StageLayout.compute(window)
		var field := layout.playfield
		assert_almost_eq(field.size.x / field.size.y, 270.0 / 480.0, 0.002, "ratio at %s" % window)
		assert_almost_eq(field.get_center().x, window.x / 2.0, 1.0, "centred x at %s" % window)
		assert_almost_eq(field.get_center().y, window.y / 2.0, 1.0, "centred y at %s" % window)


func test_the_playfield_never_exceeds_the_window():
	for window in WINDOWS:
		var field := StageLayout.compute(window).playfield
		assert_true(Rect2(Vector2.ZERO, window).grow(0.5).encloses(field), "inside %s" % window)


func test_a_phone_sized_window_is_filled_edge_to_edge():
	var layout := StageLayout.compute(Vector2(1080, 1920))
	assert_eq(layout.playfield, Rect2(0, 0, 1080, 1920))
	assert_eq(layout.scale, 4.0)


func test_a_tall_phone_is_width_limited_and_keeps_its_ratio():
	var layout := StageLayout.compute(Vector2(1080, 2340))
	assert_almost_eq(layout.playfield.size.x, 1080.0, 0.5)


func test_the_scale_snaps_to_whole_pixels_when_little_is_lost():
	assert_eq(StageLayout.compute(Vector2(1080, 1920)).scale, 4.0)
	assert_eq(StageLayout.compute(Vector2(1920, 1080)).scale, 2.0)
	assert_eq(StageLayout.compute(Vector2(2560, 1440)).scale, 3.0)


func test_the_scale_falls_back_to_the_exact_fit_when_snapping_would_waste_a_lot():
	var layout := StageLayout.compute(Vector2(1280, 720))
	assert_almost_eq(layout.scale, 1.5, 0.001)
	assert_almost_eq(layout.playfield.size.y, 720.0, 0.5)


func test_a_window_smaller_than_the_canvas_scales_down_to_fit():
	var layout := StageLayout.compute(Vector2(135, 240))
	assert_almost_eq(layout.scale, 0.5, 0.001)


func test_the_backdrop_fills_the_whole_window_at_every_size():
	for window in WINDOWS:
		assert_eq(StageLayout.compute(window).backdrop, Rect2(Vector2.ZERO, window), "backdrop at %s" % window)


func test_a_wide_desktop_window_keeps_the_column_full_height_and_centred():
	var layout := StageLayout.compute(Vector2(1920, 1080))
	assert_eq(layout.scale, 2.0)
	assert_eq(layout.playfield, Rect2(690, 60, 540, 960))
	var laptop := StageLayout.compute(Vector2(1366, 768))
	assert_almost_eq(laptop.playfield.size.y, 768.0, 0.5, "the column fills the height when the exact fit is used")
	assert_almost_eq(laptop.scale, 1.6, 0.001)


func test_a_tall_phone_is_filled_across_its_width_and_centred_in_height():
	var layout := StageLayout.compute(Vector2(390, 844))
	assert_almost_eq(layout.playfield.size.x, 390.0, 0.5)
	assert_almost_eq(layout.playfield.get_center().y, 422.0, 1.0)


func test_a_square_window_snaps_to_a_whole_scale_and_centres_the_column():
	var layout := StageLayout.compute(Vector2(1000, 1000))
	assert_eq(layout.scale, 2.0)
	assert_eq(layout.playfield, Rect2(230, 20, 540, 960))


func test_the_layout_has_no_companion_panels():
	var layout := StageLayout.compute(Vector2(3440, 1440))
	assert_false("show_companions" in layout)
	assert_false("left" in layout)
	assert_false("right" in layout)


func test_an_empty_window_gives_an_empty_layout():
	var layout := StageLayout.compute(Vector2.ZERO)
	assert_eq(layout.playfield.size, Vector2.ZERO)
	assert_eq(layout.backdrop.size, Vector2.ZERO)
