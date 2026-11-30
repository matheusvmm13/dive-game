extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _loot(points: Array) -> Array[Treasure]:
	var items: Array[Treasure] = []
	for p in points:
		items.append(Treasure.of_tier(3, p))
	return items


func _tail_stack_points(g: TrenchGraph) -> Array:
	var points := []
	for tile in g.route([]):
		if tile.is_ruin_stack:
			points.append(tile.treasures.map(func(t): return t.points))
	return points


func test_deposit_appends_a_stack_below_the_last_row_sorted_highest_first():
	var g := Factory.straight(4)
	g.deposit_ruin_stack(_loot([11, 16, 13]))
	assert_eq(g.length([]), 5)
	assert_eq(_tail_stack_points(g), [[16, 13, 11]])


func test_stack_holds_three_and_overflows_into_an_adjacent_tile():
	var g := Factory.straight(4)
	g.deposit_ruin_stack(_loot([11, 12, 13, 14, 15]))
	assert_eq(g.length([]), 6)
	assert_eq(_tail_stack_points(g), [[15, 14, 13], [12, 11]])


func test_depositing_nothing_adds_no_stack():
	var g := Factory.straight(4)
	g.deposit_ruin_stack(_loot([]))
	assert_eq(g.length([]), 4)


func test_a_second_blackout_merges_into_one_sorted_stack():
	var g := Factory.straight(4)
	g.deposit_ruin_stack(_loot([11, 12]))
	g.deposit_ruin_stack(_loot([16, 13]))
	assert_eq(_tail_stack_points(g), [[16, 13, 12], [11]])


func test_a_stack_survives_collapse_while_it_holds_treasure():
	var g := Factory.straight(2)
	g.deposit_ruin_stack(_loot([12]))
	g.collapse()
	assert_eq(g.length([]), 3)


func test_an_emptied_stack_turns_into_sand_and_collapses_away():
	var g := Factory.straight(2)
	var loot := _loot([12])
	g.deposit_ruin_stack(loot)
	var stack := g.tile_at(3, [])
	stack.take(loot[0])
	assert_false(stack.is_ruin_stack)
	assert_true(stack.empty_sand)
	g.collapse()
	assert_eq(g.length([]), 2)


func test_salvage_takes_the_highest_value_treasure_from_a_stack():
	var g := Factory.straight(2)
	var loot := _loot([11, 16, 13])
	g.deposit_ruin_stack(loot)
	var tr := Factory.resolver_on(g, 3)
	assert_true(tr.play_salvage(3, 0, true))
	assert_eq(tr.carried[0].points, 16)


func test_dropping_onto_a_stack_respects_its_three_treasure_cap():
	var g := Factory.straight(2)
	g.deposit_ruin_stack(_loot([11, 12]))
	var tr := Factory.resolver_on(g, 3)
	var haul := Factory.weighted(2)
	tr.set_carried(haul)
	assert_false(tr.play_salvage(3, 0, false, haul), "2 + 2 would be 4")
	assert_true(tr.play_salvage(3, 0, false, [haul[0]] as Array[Treasure]))
	assert_eq(g.tile_at(3, []).treasures.size(), 3)
