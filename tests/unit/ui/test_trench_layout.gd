extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_one_cell_per_tile_with_its_depth():
	var dive := Factory.dive("..3.>c.v", 0)
	var cells := TrenchLayout.cells(dive)
	assert_eq(cells.size(), 8)
	assert_eq(cells[0].depth, 1)
	assert_eq(cells[7].depth, 8)


func test_a_face_down_mystery_shows_only_its_dots():
	var dive := Factory.dive("..3", 0)
	var cell := TrenchLayout.cells(dive)[2]
	assert_eq(cell.dots, 3)
	assert_eq(cell.points, -1)
	assert_eq(cell.treasure_count, 1)
	assert_false(cell.revealed)


func test_req_tile_001_hidden_relics_share_one_badge():
	var ids := {}
	for dots in range(1, 6):
		var dive := Factory.dive(str(dots), 0)
		ids[TileView.tile_id_for(TrenchLayout.cells(dive)[0])] = true
	assert_eq(ids.size(), 1, "every unopened relic uses the one hidden-relic ledge")


func test_sonar_reveals_the_points():
	var dive := Factory.dive("..3", 0)
	dive.trench.tile_at(3).revealed = true
	assert_eq(TrenchLayout.cells(dive)[2].points, Treasure.points_for(3).x)


func test_terrain_flags_come_through():
	var dive := Factory.dive(".>c<v", 0)
	var cells := TrenchLayout.cells(dive)
	assert_true(cells[0].is_sand)
	assert_eq(cells[1].current_dir, Direction.DOWN)
	assert_true(cells[2].has_coral)
	assert_false(cells[2].is_sand)
	assert_eq(cells[3].current_dir, Direction.UP)
	assert_true(cells[4].has_vent)


func test_a_ruin_stack_is_face_up_with_its_combined_points():
	var dive := Factory.dive("...", 0)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	dive.trench.deposit_lost_loot(loot)
	var cell := TrenchLayout.cells(dive)[2]
	assert_true(cell.is_stack)
	assert_eq([cell.dots, cell.points, cell.treasure_count], [4, 18, 2])


func test_rows_include_the_submarine():
	assert_eq(TrenchLayout.total_rows(Factory.dive("....", 0)), 5)


func test_the_view_follows_the_diver_without_scrolling_past_either_end():
	assert_eq(TrenchLayout.first_visible_row(0, 16, 30), 0)
	assert_eq(TrenchLayout.first_visible_row(12, 16, 30), 7)
	assert_eq(TrenchLayout.first_visible_row(29, 16, 30), 14)
	assert_eq(TrenchLayout.first_visible_row(5, 16, 15), 0, "a short trench never scrolls")


# --- forks ---------------------------------------------------------------------------

func _forked_dive() -> TurnResolver:
	var left: Array[TrenchTile] = [TrenchTile.sand(), TrenchTile.sand()]
	var right: Array[TrenchTile] = [TrenchTile.mystery(Treasure.of_dots(2, 5)), TrenchTile.mystery(Treasure.of_dots(3, 8)), TrenchTile.coral()]
	var graph := TrenchGraph.new()
	graph.add(TrenchTile.sand())
	graph.add_fork(left, right)
	graph.add(TrenchTile.mystery(Treasure.of_dots(4, 13)))
	var dive := TurnResolver.new()
	dive.set_trench(graph)
	dive.start_dive()
	return dive


func test_plain_tiles_sit_in_the_centre_and_fork_lanes_in_the_left_and_right_columns():
	var cells := TrenchLayout.cells(_forked_dive())
	assert_eq(cells.size(), 1 + 2 + 3 + 1)
	assert_eq(cells[0].column, TrenchLayout.CENTRE)
	var lanes := cells.filter(func(c: TrenchLayout.Cell) -> bool: return c.fork_index == 0)
	assert_eq(lanes.size(), 5)
	assert_eq(lanes.filter(func(c): return c.column == TrenchLayout.LEFT).map(func(c): return c.depth), [2, 3])
	assert_eq(lanes.filter(func(c): return c.column == TrenchLayout.RIGHT).map(func(c): return c.depth), [2, 3, 4])
	assert_eq(cells[cells.size() - 1].column, TrenchLayout.CENTRE)
	assert_eq(cells[cells.size() - 1].depth, 4, "the suffix follows the lane in use")


func test_the_lane_not_taken_is_marked_off_route():
	var cells := TrenchLayout.cells(_forked_dive())
	var right := cells.filter(func(c: TrenchLayout.Cell) -> bool: return c.column == TrenchLayout.RIGHT)
	assert_true(right.all(func(c): return not c.on_route))
	var left := cells.filter(func(c: TrenchLayout.Cell) -> bool: return c.column == TrenchLayout.LEFT)
	assert_true(left.all(func(c): return c.on_route))


func test_rows_cover_the_longest_lane():
	var dive := _forked_dive()
	assert_eq(TrenchLayout.total_rows(dive), 6, "the suffix is drawn below the longer lane, plus the submarine row")
	dive.trench.choose_lane(0, 1)
	assert_eq(TrenchLayout.total_rows(dive), 6, "the right lane leaves no gap")


func test_a_fork_cell_remembers_its_lane_and_fork_for_lane_switching():
	var cells := TrenchLayout.cells(_forked_dive())
	var right_first: TrenchLayout.Cell = cells.filter(func(c: TrenchLayout.Cell) -> bool: return c.column == TrenchLayout.RIGHT)[0]
	assert_eq([right_first.fork_index, right_first.lane, right_first.dots], [0, 1, 2])


func test_cells_carry_the_display_row_which_leaves_a_gap_below_the_shorter_lane():
	var dive := _forked_dive()
	var cells := TrenchLayout.cells(dive)
	var suffix: TrenchLayout.Cell = cells[cells.size() - 1]
	assert_eq([suffix.depth, suffix.row], [4, 5])
	assert_eq(TrenchLayout.total_rows(dive), 6, "rows go to the suffix, so one more than its depth")


func test_a_tap_row_and_column_find_the_depth_of_the_route_tile_there():
	var dive := _forked_dive()
	assert_eq(TrenchLayout.depth_at(dive, 1, TrenchLayout.CENTRE), 1)
	assert_eq(TrenchLayout.depth_at(dive, 2, TrenchLayout.LEFT), 2)
	assert_eq(TrenchLayout.depth_at(dive, 2, TrenchLayout.RIGHT), -1, "the lane not taken is not on the route")
	assert_eq(TrenchLayout.depth_at(dive, 5, TrenchLayout.CENTRE), 4)
	assert_eq(TrenchLayout.depth_at(dive, 9, TrenchLayout.CENTRE), -1)


func test_req_art_007_layout_same_for_seed_and_within_ranges() -> void:
	for seed_value in [1, 7, 12345, 999983]:
		var run_sign := 0
		var run_len := 0
		for row in range(1, 40):
			var offset := TrenchLayout.offset_for(seed_value, row)
			assert_eq(offset, TrenchLayout.offset_for(seed_value, row), "same seed, same offset")
			assert_between(offset, -TrenchLayout.OFFSET_MAX, TrenchLayout.OFFSET_MAX, "offset in range")
			var pitch := TrenchLayout.pitch_for(seed_value, row)
			assert_between(pitch, TrenchLayout.PITCH_MIN, TrenchLayout.PITCH_MAX, "pitch in range")
			var sign_now := 1 if offset >= 0 else -1
			run_len = run_len + 1 if sign_now == run_sign else 1
			run_sign = sign_now
			assert_lte(run_len, TrenchLayout.SAME_SIGN_MAX, "no sign repeats more than twice (seed %d row %d)" % [seed_value, row])
		assert_eq(TrenchLayout.offset_for(seed_value, 0), 0, "the berth is centred")
		assert_eq(TrenchLayout.row_y(seed_value, 0), 0)
		assert_gt(TrenchLayout.row_y(seed_value, 5), TrenchLayout.row_y(seed_value, 4), "rows go down")
	var distinct := {}
	for seed_value in range(1, 30):
		distinct[TrenchLayout.offset_for(seed_value, 3)] = true
	assert_gt(distinct.size(), 5, "different seeds give different layouts")


func test_fork_lanes_sit_one_gap_apart() -> void:
	var left := TrenchLayout.cell_x(5, 4, TrenchLayout.LEFT)
	var right := TrenchLayout.cell_x(5, 4, TrenchLayout.RIGHT)
	assert_eq(right - left, TrenchLayout.FORK_GAP)


func test_the_cached_chain_equals_the_naive_chain() -> void:
	for seed_value in [0, 7, 12345, 987654321]:
		var run_sign := 0
		var run_len := 0
		var y := 0
		for row in range(1, 40):
			var raw := int(TrenchLayout.mix(seed_value, row, 1) % (TrenchLayout.OFFSET_MAX * 2 + 1)) - TrenchLayout.OFFSET_MAX
			var sign_now := 1 if raw >= 0 else -1
			if sign_now == run_sign and run_len >= TrenchLayout.SAME_SIGN_MAX:
				raw = -raw if raw != 0 else -1
				sign_now = -sign_now
			if sign_now == run_sign:
				run_len += 1
			else:
				run_sign = sign_now
				run_len = 1
			y += TrenchLayout.pitch_for(seed_value, row)
			assert_eq(TrenchLayout.offset_for(seed_value, row), raw, "offset %d/%d" % [seed_value, row])
			assert_eq(TrenchLayout.row_y(seed_value, row), y, "y %d/%d" % [seed_value, row])
	assert_eq(TrenchLayout.offset_for(7, 30), TrenchLayout.offset_for(7, 30), "a second call gives the same value")
	assert_eq(TrenchLayout.row_y(7, 0), 0)
