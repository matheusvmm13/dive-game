extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_straight_trench_length_counts_rows():
	var g := Factory.straight(24)
	assert_eq(g.length([]), 24)


func test_tile_at_uses_one_based_depth_and_has_no_tile_at_sub_or_past_end():
	var g := Factory.straight(3)
	assert_null(g.tile_at(0, []), "depth 0 is the submarine")
	assert_not_null(g.tile_at(1, []))
	assert_not_null(g.tile_at(3, []))
	assert_null(g.tile_at(4, []), "past TrenchEnd")


func test_fork_route_length_follows_the_chosen_lane():
	var g := Factory.with_fork(3, Factory.tiles(1), Factory.tiles(3), 2)
	assert_eq(g.fork_count(), 1)
	assert_eq(g.length([ForkBlock.LEFT]), 3 + 1 + 2)
	assert_eq(g.length([ForkBlock.RIGHT]), 3 + 3 + 2)


func test_unchosen_fork_defaults_to_the_left_lane():
	var g := Factory.with_fork(3, Factory.tiles(1), Factory.tiles(3), 2)
	assert_eq(g.length([]), g.length([ForkBlock.LEFT]))


func test_route_returns_the_tiles_of_the_chosen_lane():
	var left := Factory.tiles(2)
	var right := Factory.tiles(2)
	var g := Factory.with_fork(1, left, right, 1)
	assert_same(g.tile_at(2, [ForkBlock.LEFT]), left[0])
	assert_same(g.tile_at(3, [ForkBlock.RIGHT]), right[1])


func test_fork_entry_depth_is_the_first_lane_row():
	var g := Factory.with_fork(3, Factory.tiles(3), Factory.tiles(3), 2)
	assert_eq(g.fork_entry_depth(0, []), 4)
	assert_eq(g.fork_entry_depth(1, []), -1, "no such fork")


func test_collapse_removes_empty_sand_and_pulls_deeper_tiles_up():
	var g := TrenchGraph.new()
	var deep := TrenchTile.plain()
	g.add_row(TrenchTile.plain())
	g.add_row(TrenchTile.empty())
	g.add_row(TrenchTile.empty())
	g.add_row(deep)
	g.collapse()
	assert_eq(g.length([]), 2)
	assert_same(g.tile_at(2, []), deep)


func test_collapse_keeps_empty_tiles_that_carry_a_vent_or_current():
	var g := TrenchGraph.new()
	var vent := TrenchTile.vent()
	vent.empty_sand = true
	var current := TrenchTile.with_current(Direction.DOWN, 1)
	current.empty_sand = true
	g.add_row(vent)
	g.add_row(current)
	g.add_row(TrenchTile.empty())
	g.collapse()
	assert_eq(g.length([]), 2)


func test_collapse_shrinks_each_lane_independently_into_a_shortcut():
	var left: Array[TrenchTile] = [TrenchTile.empty(), TrenchTile.empty(), TrenchTile.plain()]
	var g := Factory.with_fork(2, left, Factory.tiles(3), 1)
	g.collapse()
	assert_eq(g.fork_count(), 1, "both lanes still have tiles")
	assert_eq(g.length([ForkBlock.LEFT]), 2 + 1 + 1, "left became a 1-tile shortcut")
	assert_eq(g.length([ForkBlock.RIGHT]), 2 + 3 + 1)


func test_collapse_unwraps_a_fork_when_a_lane_has_no_tiles_left():
	var left: Array[TrenchTile] = [TrenchTile.empty(), TrenchTile.empty()]
	var right := Factory.tiles(3)
	var g := Factory.with_fork(1, left, right, 1)
	g.collapse()
	assert_eq(g.fork_count(), 0, "fork unwraps to single file")
	assert_eq(g.length([]), 1 + 3 + 1)
	assert_same(g.tile_at(2, []), right[0])


func test_collapse_drops_a_fork_whose_lanes_are_both_empty():
	var left: Array[TrenchTile] = [TrenchTile.empty()]
	var right: Array[TrenchTile] = [TrenchTile.empty()]
	var g := Factory.with_fork(1, left, right, 1)
	g.collapse()
	assert_eq(g.fork_count(), 0)
	assert_eq(g.length([]), 2)


func test_reactivate_vents_reaches_vents_inside_fork_lanes():
	var vent := TrenchTile.vent()
	vent.vent_dormant = true
	var left: Array[TrenchTile] = [vent]
	var g := Factory.with_fork(1, left, Factory.tiles(1), 1)
	g.reactivate_vents()
	assert_false(vent.vent_dormant)


func test_all_tiles_say_which_lane_each_tile_is_in():
	var g := Factory.with_fork(1, Factory.tiles(1), Factory.tiles(1), 1)
	var lanes := []
	for entry in g.all_tiles([]):
		lanes.append(entry.lane)
	assert_eq(lanes, [TrenchGraph.SINGLE_FILE, ForkBlock.LEFT, ForkBlock.RIGHT, TrenchGraph.SINGLE_FILE])
