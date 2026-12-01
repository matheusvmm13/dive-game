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


func test_a_phone_sized_window_fills_it_without_companions():
	var layout := StageLayout.compute(Vector2(1080, 1920))
	assert_eq(layout.playfield, Rect2(0, 0, 1080, 1920))
	assert_eq(layout.scale, 4.0)
	assert_false(layout.show_companions)
	assert_eq(layout.left.size, Vector2.ZERO)
	assert_eq(layout.right.size, Vector2.ZERO)


func test_a_tall_phone_is_width_limited_and_keeps_its_ratio():
	var layout := StageLayout.compute(Vector2(1080, 2340))
	assert_almost_eq(layout.playfield.size.x, 1080.0, 0.5)
	assert_false(layout.show_companions)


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
	assert_false(layout.show_companions)


func test_companions_are_hidden_when_the_leftover_width_is_under_two_panels():
	var window := Vector2(1080 + 2 * StageLayout.PANEL_MIN - 1.0, 1920)
	var layout := StageLayout.compute(window)
	assert_false(layout.show_companions)
	assert_eq(layout.left.size, Vector2.ZERO)


func test_companions_show_when_the_leftover_fits_two_panels_and_the_playfield_keeps_its_size():
	var narrow := StageLayout.compute(Vector2(1080, 1920))
	var wide := StageLayout.compute(Vector2(1080 + 2 * StageLayout.PANEL_MIN, 1920))
	assert_true(wide.show_companions)
	assert_eq(wide.playfield.size, narrow.playfield.size)
	assert_almost_eq(wide.left.size.x, StageLayout.PANEL_MIN, 0.5)
	assert_almost_eq(wide.right.size.x, StageLayout.PANEL_MIN, 0.5)


func test_panels_hug_the_playfield_and_match_its_height():
	var layout := StageLayout.compute(Vector2(1920, 1080))
	assert_true(layout.show_companions)
	assert_almost_eq(layout.left.end.x, layout.playfield.position.x, 0.5)
	assert_almost_eq(layout.right.position.x, layout.playfield.end.x, 0.5)
	assert_eq(layout.left.position.y, layout.playfield.position.y)
	assert_eq(layout.left.size.y, layout.playfield.size.y)
	assert_eq(layout.right.size.y, layout.playfield.size.y)


func test_panels_never_grow_past_their_maximum_and_never_overlap_the_window_edge():
	var layout := StageLayout.compute(Vector2(3440, 1440))
	assert_true(layout.show_companions)
	assert_almost_eq(layout.left.size.x, StageLayout.PANEL_MAX, 0.5)
	assert_gte(layout.left.position.x, 0.0)
	assert_lte(layout.right.end.x, 3440.0)


func test_a_desktop_window_has_a_scale_for_panels_that_matches_the_playfield():
	var layout := StageLayout.compute(Vector2(1920, 1080))
	assert_eq(layout.panel_logical_size(layout.left), layout.left.size / layout.scale)


func test_an_empty_window_gives_an_empty_layout():
	var layout := StageLayout.compute(Vector2.ZERO)
	assert_eq(layout.playfield.size, Vector2.ZERO)
	assert_false(layout.show_companions)
