extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const LEFT := ForkBlock.LEFT
const RIGHT := ForkBlock.RIGHT


func _dive(g: TrenchGraph, depth: int = 0) -> TurnResolver:
	return Factory.resolver_on(g, depth)


func _cell_at(cells: Array[TrenchLayout.Cell], depth: int, column: int) -> TrenchLayout.Cell:
	for cell in cells:
		if cell.depth == depth and cell.column == column:
			return cell
	return null


func test_single_file_rows_sit_in_the_centre_column_in_depth_order():
	var tr := _dive(Factory.straight(5))
	var cells := TrenchLayout.cells(tr)
	assert_eq(cells.size(), 5)
	for i in 5:
		assert_eq(cells[i].depth, i + 1)
		assert_eq(cells[i].column, TrenchLayout.CENTRE)
		assert_eq(cells[i].flat_index, tr.trench.tile_index(cells[i].tile))


func test_fork_lanes_use_the_left_and_right_columns_at_the_same_depths():
	var tr := _dive(Factory.with_fork(1, Factory.tiles(2), Factory.tiles(2), 1))
	var cells := TrenchLayout.cells(tr)
	assert_eq(cells.size(), 6)
	assert_not_null(_cell_at(cells, 2, TrenchLayout.LEFT_LANE))
	assert_not_null(_cell_at(cells, 3, TrenchLayout.LEFT_LANE))
	assert_not_null(_cell_at(cells, 2, TrenchLayout.RIGHT_LANE))
	assert_not_null(_cell_at(cells, 3, TrenchLayout.RIGHT_LANE))
	assert_not_null(_cell_at(cells, 4, TrenchLayout.CENTRE))


func test_a_collapsed_shortcut_lane_is_drawn_shorter():
	var left: Array[TrenchTile] = [TrenchTile.plain()]
	var tr := _dive(Factory.with_fork(1, left, Factory.tiles(3), 1))
	var cells := TrenchLayout.cells(tr)
	assert_not_null(_cell_at(cells, 2, TrenchLayout.LEFT_LANE))
	assert_null(_cell_at(cells, 3, TrenchLayout.LEFT_LANE))
	assert_not_null(_cell_at(cells, 4, TrenchLayout.RIGHT_LANE))
	assert_eq(TrenchLayout.total_rows(tr), 5, "sub row + the deepest tile, which is the right lane's depth 4")


func test_total_rows_counts_the_submarine_row_and_the_deepest_tile():
	assert_eq(TrenchLayout.total_rows(_dive(Factory.straight(24))), 25)
	var forked := _dive(Factory.with_fork(1, Factory.tiles(2), Factory.tiles(3), 1))
	assert_eq(TrenchLayout.total_rows(forked), 5, "sub row + depth 4 (the right lane's last row and the tail on the left route)")


func test_hidden_treasure_shows_a_question_mark_until_revealed():
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.with_treasure(Treasure.of_tier(3, 13)))
	var tr := _dive(g)
	var cell := TrenchLayout.cells(tr)[0]
	assert_eq(cell.hidden_loot, 1)
	assert_eq(cell.visible_tiers, [] as Array[int])
	g.tile_at(1, []).revealed = true
	cell = TrenchLayout.cells(tr)[0]
	assert_eq(cell.hidden_loot, 0)
	assert_eq(cell.visible_tiers, [3] as Array[int])


func test_ruin_stacks_show_every_tier_face_up():
	var g := Factory.straight(1)
	g.deposit_ruin_stack([Treasure.of_tier(4, 22), Treasure.of_tier(2, 8)] as Array[Treasure])
	var cells := TrenchLayout.cells(_dive(g))
	var stack := cells[1]
	assert_true(stack.is_stack)
	assert_eq(stack.visible_tiers, [4, 2] as Array[int])
	assert_eq(stack.hidden_loot, 0)


func test_terrain_features_are_reported_per_cell():
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.with_current(Direction.DOWN, 2))
	var vent := TrenchTile.vent()
	g.add_row(vent)
	var spent := TrenchTile.vent()
	g.add_row(spent)
	var cache := TrenchTile.plain()
	cache.has_gadget_cache = true
	g.add_row(cache)
	g.add_row(TrenchTile.empty())
	var tr := _dive(g)
	spent.vent_dormant = true # after start_dive, which reactivates vents
	var cells := TrenchLayout.cells(tr)
	assert_eq([cells[0].current_dir, cells[0].current_strength], [Direction.DOWN, 2])
	assert_eq(cells[1].vent, TrenchLayout.VENT_ACTIVE)
	assert_eq(cells[2].vent, TrenchLayout.VENT_DORMANT)
	assert_eq(cells[0].vent, TrenchLayout.VENT_NONE)
	assert_true(cells[3].has_cache)
	assert_true(cells[4].is_sand)
	assert_false(cells[3].is_sand)


func test_the_player_column_follows_the_lane_they_are_in():
	var g := Factory.with_fork(1, Factory.tiles(2), Factory.tiles(2), 1)
	var tr := _dive(g, 0)
	assert_eq(TrenchLayout.player_column(tr), TrenchLayout.CENTRE, "at the submarine")
	tr.depth = 1
	assert_eq(TrenchLayout.player_column(tr), TrenchLayout.CENTRE)
	tr.depth = 2
	assert_eq(TrenchLayout.player_column(tr), TrenchLayout.LEFT_LANE)
	tr.depth = 0
	assert_true(tr.choose_lane(0, RIGHT))
	tr.depth = 3
	assert_eq(TrenchLayout.player_column(tr), TrenchLayout.RIGHT_LANE)


func test_the_view_scrolls_to_keep_the_player_in_the_upper_third_and_clamps():
	assert_eq(TrenchLayout.first_visible_row(0, 16, 25), 0)
	assert_eq(TrenchLayout.first_visible_row(10, 16, 25), 10 - 5, "player a third of the way down")
	assert_eq(TrenchLayout.first_visible_row(24, 16, 25), 9, "clamped so the last row is the bottom")
	assert_eq(TrenchLayout.first_visible_row(3, 16, 8), 0, "short trench never scrolls")
