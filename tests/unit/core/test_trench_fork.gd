extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _lane(spec: String) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	for tile in Factory.trench(spec).tiles:
		lane.append(tile)
	return lane


## "." sand; "x" marks of the suffix; fork at depth 2 with a short left and a long right lane.
func _forked() -> TrenchGraph:
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add_fork(_lane(".."), _lane("223"))
	g.add(TrenchTile.mystery(Treasure.of_dots(4, 13)))
	return g


func test_the_route_follows_the_default_left_lane_then_the_rest_of_the_trench():
	var g := _forked()
	assert_eq(g.length(), 1 + 2 + 1)
	assert_true(g.tile_at(2).is_empty_sand())
	assert_true(g.tile_at(4).is_mystery(), "the suffix follows the short lane")
	assert_eq(g.tile_at(4).highest_dots(), 4)


func test_a_fork_reports_where_it_starts_and_how_long_each_lane_is():
	var info := _forked().forks()[0]
	assert_eq(info.start, 2)
	assert_eq(info.lane_length(0), 2)
	assert_eq(info.lane_length(1), 3)
	assert_eq(info.rows(), 3)
	assert_eq(info.chosen, 0)
	assert_eq(info.index, 0)


func test_choosing_the_other_lane_rebuilds_the_route_and_shifts_the_suffix():
	var g := _forked()
	assert_true(g.choose_lane(0, 1))
	assert_eq(g.length(), 1 + 3 + 1)
	assert_true(g.tile_at(2).is_mystery())
	assert_eq(g.tile_at(2).highest_dots(), 2)
	assert_eq(g.tile_at(4).highest_dots(), 3)
	assert_eq(g.tile_at(5).highest_dots(), 4, "the suffix moved down a tile")
	assert_true(g.choose_lane(0, 0))
	assert_eq(g.length(), 4)


func test_an_unknown_fork_or_lane_cannot_be_chosen():
	var g := _forked()
	assert_false(g.choose_lane(1, 0))
	assert_false(g.choose_lane(0, 2))
	assert_false(g.choose_lane(-1, 0))


func test_placements_list_both_lanes_at_their_depths_with_route_flags():
	var g := _forked()
	var found := g.placements()
	var in_fork := found.filter(func(p: TrenchGraph.Placement) -> bool: return p.fork_index == 0)
	assert_eq(in_fork.size(), 5)
	var right := in_fork.filter(func(p: TrenchGraph.Placement) -> bool: return p.lane == 1)
	assert_eq(right.map(func(p): return p.depth), [2, 3, 4])
	assert_true(in_fork.filter(func(p): return p.lane == 0).all(func(p): return p.on_route))
	assert_false(right[0].on_route)
	var plain := found.filter(func(p: TrenchGraph.Placement) -> bool: return p.fork_index == -1)
	assert_eq(plain.map(func(p): return p.depth), [1, 4])


func test_tiles_in_the_other_lane_are_not_on_the_route():
	var g := _forked()
	var off_route: TrenchTile = g.forks()[0].lane_tiles(1)[0]
	assert_eq(g.depth_of(off_route), -1)
	assert_eq(g.all_tiles().size(), 1 + 2 + 3 + 1)
	assert_true(g.all_tiles().has(off_route))


func test_sonar_and_walking_only_see_the_route():
	var g := _forked()
	assert_eq(g.tiles_below(0).size(), 4)


func test_each_lane_collapses_on_its_own_and_the_route_slides_up():
	var g := TrenchGraph.new()
	g.add_fork(_lane(".1"), _lane("2."))
	g.add(TrenchTile.sand())
	g.add(TrenchTile.mystery(Treasure.of_dots(3, 8)))
	var plan := g.collapse()
	var info := g.forks()[0]
	assert_eq([info.lane_length(0), info.lane_length(1)], [1, 1])
	assert_eq(g.length(), 2)
	assert_true(g.tile_at(2).is_mystery())
	assert_eq(plan.vanished().size(), 2, "the route's sand: the left lane's and the suffix's")


func test_a_fork_whose_lane_empties_unwraps_into_the_other_lane():
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add_fork(_lane(".."), _lane("23"))
	g.add(TrenchTile.mystery(Treasure.of_dots(4, 13)))
	g.collapse()
	assert_eq(g.forks().size(), 0)
	assert_eq(g.length(), 3)
	assert_eq(g.tile_at(1).highest_dots(), 2)
	assert_eq(g.tile_at(2).highest_dots(), 3)
	assert_eq(g.tile_at(3).highest_dots(), 4)


func test_unwrapping_works_even_when_the_emptied_lane_was_the_one_in_use():
	var g := TrenchGraph.new()
	g.add_fork(_lane(".."), _lane("2."))
	g.choose_lane(0, 0)
	g.collapse()
	assert_eq(g.forks().size(), 0)
	assert_eq(g.length(), 1)
	assert_eq(g.tile_at(1).highest_dots(), 2)


func test_a_fork_with_both_lanes_empty_disappears():
	var g := TrenchGraph.new()
	g.add_fork(_lane(".."), _lane("."))
	g.add(TrenchTile.mystery(Treasure.of_dots(1, 3)))
	g.collapse()
	assert_eq(g.forks().size(), 0)
	assert_eq(g.length(), 1)


func test_collapse_keeps_a_fork_while_both_lanes_keep_a_tile():
	var g := _forked()
	g.add_fork(_lane("1"), _lane("2"))
	g.collapse()
	assert_eq(g.forks().size(), 1, "the first fork unwrapped; the second stays")


func test_a_clone_keeps_the_fork_and_the_lane_choice_separate():
	var g := _forked()
	g.choose_lane(0, 1)
	var copy := g.clone()
	assert_eq(copy.forks()[0].chosen, 1)
	copy.choose_lane(0, 0)
	assert_eq(g.forks()[0].chosen, 1)
	copy.all_tiles()[0].smash()
	assert_ne(copy.all_tiles(), g.all_tiles())


func test_a_ruin_stack_goes_below_a_fork_that_ends_the_trench():
	var g := TrenchGraph.new()
	g.add_fork(_lane("2"), _lane("3"))
	g.deposit_ruin_stack([Treasure.of_dots(2, 5)] as Array[Treasure])
	assert_eq(g.length(), 2)
	assert_true(g.tile_at(2).is_ruin_stack)


# --- display rows: the suffix sits below the longer lane --------------------------------

func test_the_suffix_is_drawn_below_the_longer_lane_even_when_the_route_is_shorter():
	var g := _forked()
	var plain := g.placements().filter(func(p: TrenchGraph.Placement) -> bool: return p.fork_index == -1)
	assert_eq(plain.map(func(p): return p.depth), [1, 4])
	assert_eq(plain.map(func(p): return p.row), [1, 5], "the left lane is a tile shorter than the right")
	var lanes := g.placements().filter(func(p: TrenchGraph.Placement) -> bool: return p.fork_index == 0)
	assert_eq(lanes.map(func(p): return p.row), lanes.map(func(p): return p.depth), "lane tiles keep their depth as their row")


func test_the_row_of_a_depth_follows_the_lane_in_use():
	var g := _forked()
	assert_eq(g.row_of(0), 0)
	assert_eq(g.row_of(1), 1)
	assert_eq(g.row_of(3), 3)
	assert_eq(g.row_of(4), 5, "past the short lane")
	g.choose_lane(0, 1)
	assert_eq(g.row_of(4), 4, "the long lane leaves no gap")
	assert_eq(g.row_of(5), 5)


func test_a_fork_knows_its_first_row():
	var g := _forked()
	assert_eq(g.forks()[0].start_row, 2)


func test_rows_after_two_forks_add_up():
	var g := TrenchGraph.new()
	g.add_fork(_lane("."), _lane(".."))
	g.add(TrenchTile.sand())
	g.add_fork(_lane("."), _lane("..."))
	g.add(TrenchTile.sand())
	var last := g.placements().filter(func(p: TrenchGraph.Placement) -> bool: return p.fork_index == -1)
	assert_eq(last.map(func(p): return p.row), [3, 7])
	assert_eq(g.forks()[1].start_row, 4)
