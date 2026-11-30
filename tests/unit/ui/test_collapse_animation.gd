extends GutTest


func _plan() -> CollapsePlan:
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add(TrenchTile.mystery(Treasure.of_dots(2, 5)))
	g.add(TrenchTile.sand())
	g.add(TrenchTile.mystery(Treasure.of_dots(3, 8)))
	return g.collapse()


func _frame_for(frames: Array[CollapseAnimation.Frame], from_depth: int) -> CollapseAnimation.Frame:
	return frames.filter(func(f: CollapseAnimation.Frame) -> bool: return f.from_depth == from_depth)[0]


func test_at_the_start_every_tile_is_where_it_was_and_fully_visible():
	var frames := CollapseAnimation.frames(_plan(), 0.0)
	assert_eq(frames.size(), 4)
	for frame in frames:
		assert_eq(frame.row, float(frame.from_depth))
		assert_eq(frame.alpha, 1.0)


func test_empty_sand_fades_out_first_while_the_rest_hold_still():
	var frames := CollapseAnimation.frames(_plan(), CollapseAnimation.FADE_SHARE / 2.0)
	assert_almost_eq(_frame_for(frames, 1).alpha, 0.5, 0.001)
	assert_almost_eq(_frame_for(frames, 3).alpha, 0.5, 0.001)
	assert_eq(_frame_for(frames, 2).alpha, 1.0)
	assert_eq(_frame_for(frames, 2).row, 2.0)
	assert_eq(_frame_for(frames, 4).row, 4.0)


func test_after_the_fade_deeper_tiles_slide_up_into_the_gaps():
	var halfway := CollapseAnimation.FADE_SHARE + (1.0 - CollapseAnimation.FADE_SHARE) / 2.0
	var frames := CollapseAnimation.frames(_plan(), halfway)
	var first := _frame_for(frames, 2)
	var second := _frame_for(frames, 4)
	assert_gt(first.row, 1.0)
	assert_lt(first.row, 2.0)
	assert_gt(second.row, 2.0)
	assert_lt(second.row, 4.0)
	assert_eq(_frame_for(frames, 1).alpha, 0.0)


func test_at_the_end_survivors_sit_at_their_new_depths_and_sand_is_gone():
	var frames := CollapseAnimation.frames(_plan(), 1.0)
	assert_eq(_frame_for(frames, 2).row, 1.0)
	assert_eq(_frame_for(frames, 4).row, 2.0)
	assert_eq(_frame_for(frames, 1).alpha, 0.0)
	assert_eq(_frame_for(frames, 3).alpha, 0.0)
	assert_eq(_frame_for(frames, 2).alpha, 1.0)


func test_progress_outside_zero_to_one_is_clamped():
	var before := CollapseAnimation.frames(_plan(), -3.0)
	var after := CollapseAnimation.frames(_plan(), 9.0)
	assert_eq(_frame_for(before, 2).row, 2.0)
	assert_eq(_frame_for(after, 2).row, 1.0)


func test_a_time_in_seconds_maps_onto_progress():
	assert_eq(CollapseAnimation.progress_at(0.0), 0.0)
	assert_eq(CollapseAnimation.progress_at(CollapseAnimation.DURATION / 2.0), 0.5)
	assert_eq(CollapseAnimation.progress_at(99.0), 1.0)
	assert_true(CollapseAnimation.is_finished(CollapseAnimation.DURATION))
	assert_false(CollapseAnimation.is_finished(0.1))


func test_each_frame_carries_its_tile_so_the_painter_can_draw_it():
	var frames := CollapseAnimation.frames(_plan(), 0.0)
	assert_true(_frame_for(frames, 2).tile.is_mystery())
	assert_true(_frame_for(frames, 1).tile.is_empty_sand())
