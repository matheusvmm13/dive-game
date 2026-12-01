extends GutTest

## The gauge's geometry and its readability: where fills and pace ticks fall in the
## glass, that hatching never leaves the tube, and the colours it relies on.

const INNER := Rect2(60, 4, 150, 9)


func test_points_map_linearly_into_the_glass_and_clamp_at_its_ends():
	assert_eq(LedgerPainter.x_for(INNER, 0, 27), 60.0)
	assert_eq(LedgerPainter.x_for(INNER, 27, 27), 210.0)
	assert_almost_eq(LedgerPainter.x_for(INNER, 9, 27), 110.0, 0.001)
	assert_eq(LedgerPainter.x_for(INNER, 99, 27), 210.0)
	assert_eq(LedgerPainter.x_for(INNER, -3, 27), 60.0)
	assert_eq(LedgerPainter.x_for(INNER, 5, 0), 210.0, "a zero quota is a full tube, never a divide by zero")


func test_pace_ticks_sit_inside_the_glass_and_in_order():
	var xs := LedgerPainter.tick_positions(INNER, LedgerModel.pace_ticks_for(44, 4), 44)
	assert_eq(xs.size(), 3)
	for i in xs.size():
		assert_gt(xs[i], INNER.position.x)
		assert_lt(xs[i], INNER.end.x)
		if i > 0:
			assert_gt(xs[i], xs[i - 1])


func test_hatch_lines_stay_inside_their_span_and_the_tube():
	var span := Vector2(80, 130)
	var lines := LedgerPainter.hatch_lines(INNER, span.x, span.y, 4.0)
	assert_gt(lines.size(), 5)
	for line in lines:
		for point in [line[0], line[1]]:
			assert_gte(point.x, span.x - 0.001)
			assert_lte(point.x, span.y + 0.001)
			assert_gte(point.y, INNER.position.y - 0.001)
			assert_lte(point.y, INNER.end.y + 0.001)


func test_hatch_lines_slant_the_same_way_and_a_narrow_span_still_hatches():
	for line in LedgerPainter.hatch_lines(INNER, 80.0, 130.0, 4.0):
		assert_gt(line[1].x - line[0].x, 0.0, "left to right as they climb")
		assert_gt(line[0].y - line[1].y, 0.0)
	assert_gt(LedgerPainter.hatch_lines(INNER, 80.0, 84.0, 4.0).size(), 0)


func test_an_empty_or_reversed_span_draws_no_hatching():
	assert_eq(LedgerPainter.hatch_lines(INNER, 90.0, 90.0, 4.0).size(), 0)
	assert_eq(LedgerPainter.hatch_lines(INNER, 100.0, 90.0, 4.0).size(), 0)


func test_the_question_mark_sits_in_the_middle_of_a_wide_uncertain_stretch_or_at_the_end_of_a_narrow_one():
	assert_almost_eq(LedgerPainter.question_x(100.0, 140.0), 120.0, 0.001)
	assert_almost_eq(LedgerPainter.question_x(100.0, 104.0), 104.0 + 2.0, 0.001)


func test_one_bell_per_dive_spaced_from_the_right_edge_inwards():
	var xs := LedgerPainter.bell_positions(263.0, 3)
	assert_eq(xs.size(), 3)
	assert_eq(xs[2], 263.0 - LedgerPainter.BELL_HALF)
	assert_lt(xs[0], xs[1])
	assert_lt(xs[1], xs[2])
	assert_eq(LedgerPainter.bell_positions(263.0, 0).size(), 0)


func test_the_gauge_text_colours_pass_wcag_on_the_glass():
	for pair in [[UiKit.INK, UiKit.GLASS], [UiKit.GOOD, UiKit.GLASS], [UiKit.WARN, UiKit.GLASS], [UiKit.BAD, UiKit.GLASS], [UiKit.DIM, UiKit.GLASS]]:
		assert_gte(UiKit.contrast(pair[0], pair[1]), 4.5)
	assert_gte(UiKit.contrast(LedgerPainter.OUTLINE, UiKit.INK), 4.5, "the outline round the digits separates them from the gold behind")


const COLUMN := Rect2(0, 0, 12, 200)


func test_the_column_fills_from_the_bottom_up():
	assert_eq(LedgerPainter.y_for(COLUMN, 0.0, 27), 200.0, "empty is the foot")
	assert_eq(LedgerPainter.y_for(COLUMN, 27.0, 27), 0.0, "full is the head")
	assert_almost_eq(LedgerPainter.y_for(COLUMN, 13.5, 27), 100.0, 0.001)
	assert_eq(LedgerPainter.y_for(COLUMN, 99.0, 27), 0.0, "over quota stays in the tube")
	assert_eq(LedgerPainter.y_for(COLUMN, 5.0, 0), 0.0)


func test_pace_ticks_sit_on_the_column_at_each_dives_share():
	var ys := LedgerPainter.tick_ys(COLUMN, [9, 18], 27)
	assert_eq(ys.size(), 2)
	assert_almost_eq(ys[0], LedgerPainter.y_for(COLUMN, 9.0, 27), 0.001)
	assert_gt(ys[0], ys[1], "the second tick is higher")


func test_the_column_hatching_stays_inside_the_glass_and_covers_its_span():
	var lines := LedgerPainter.column_hatch_lines(COLUMN, 40.0, 120.0, 4.0)
	assert_gt(lines.size(), 10)
	for line in lines:
		for point in line:
			assert_between(point.x, COLUMN.position.x - 0.001, COLUMN.end.x + 0.001)
			assert_between(point.y, 40.0 - 0.001, 120.0 + 0.001)
	assert_eq(LedgerPainter.column_hatch_lines(COLUMN, 120.0, 120.0, 4.0).size(), 0)
	assert_eq(LedgerPainter.column_hatch_lines(COLUMN, 120.0, 40.0, 4.0).size(), 0, "an inverted span is empty")


func test_the_column_painter_draws_every_state_without_errors():
	var holder := Control.new()
	add_child_autofree(holder)
	var gold := LedgerModel.new()
	gold.banked = 12
	gold.quota = 27
	gold.pace_ticks = [9, 18]
	var ghost := LedgerModel.new()
	ghost.banked = 6
	ghost.quota = 27
	ghost.ghost_known = 4
	ghost.ghost_min = 6
	ghost.ghost_max = 12
	ghost.unknown_count = 1
	ghost.pace_ticks = [9, 18]
	ghost.last_dive_warning = true
	var met := LedgerModel.new()
	met.banked = 30
	met.quota = 27
	met.quota_met_stamp = true
	holder.draw.connect(func() -> void:
		for model in [gold, ghost, met]:
			LedgerPainter.paint_column(holder, UiMetrics.ledger_column_rect(), model, 1.0))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(true)


func test_hatching_runs_right_up_to_the_end_of_its_span():
	var lines := LedgerPainter.hatch_lines(INNER, 80.0, 130.0, 4.0)
	var last_start := 0.0
	var reaches_end := false
	for line in lines:
		last_start = maxf(last_start, line[0].x)
		if absf(line[1].x - 130.0) < 0.001:
			reaches_end = true
	assert_gte(last_start, 130.0 - 4.0, "the last stripe starts within one gap of the end")
	assert_true(reaches_end)
