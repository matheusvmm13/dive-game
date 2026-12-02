extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_depth_is_the_one_based_row_and_depth_zero_is_the_submarine():
	var g := Factory.sand_trench(3)
	assert_eq(g.length(), 3)
	assert_null(g.tile_at(0))
	assert_not_null(g.tile_at(1))
	assert_not_null(g.tile_at(3))
	assert_null(g.tile_at(4))
	assert_eq(g.depth_of(g.tile_at(2)), 2)
	assert_eq(g.depth_of(TrenchTile.sand()), -1)


func test_collapse_removes_empty_sand_and_pulls_deeper_tiles_up():
	var g := TrenchGraph.new()
	var deep := TrenchTile.mystery(Treasure.of_dots(3, 8))
	g.add(TrenchTile.mystery(Treasure.of_dots(1, 2)))
	g.add(TrenchTile.sand())
	g.add(TrenchTile.sand())
	g.add(deep)
	g.collapse()
	assert_eq(g.length(), 2)
	assert_same(g.tile_at(2), deep)


func test_collapse_keeps_currents_vents_coral_and_unemptied_mysteries():
	var g := TrenchGraph.new()
	g.add(TrenchTile.current(Direction.UP))
	g.add(TrenchTile.vent())
	g.add(TrenchTile.coral())
	g.add(TrenchTile.mystery(Treasure.of_dots(2, 4)))
	g.collapse()
	assert_eq(g.length(), 4)


func test_smashed_coral_is_sand_and_collapses_away_later():
	var g := TrenchGraph.new()
	g.add(TrenchTile.coral())
	g.add(TrenchTile.mystery(Treasure.of_dots(2, 4)))
	g.tile_at(1).smash()
	g.collapse()
	assert_eq(g.length(), 1)


func test_blackout_loot_goes_into_one_stack_on_the_very_bottom_tile():
	var g := Factory.sand_trench(3)
	g.deposit_ruin_stack([Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)] as Array[Treasure])
	assert_eq(g.length(), 3, "no tile is added")
	var bottom := g.tile_at(3)
	assert_true(bottom.is_ruin_stack)
	assert_eq(bottom.treasures.size(), 2)
	for t in bottom.treasures:
		assert_true(t.stacked)


func test_a_second_blackout_joins_the_same_stack_and_a_mystery_on_the_bottom_tile_is_absorbed():
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add(TrenchTile.mystery(Treasure.of_dots(5, 20)))
	g.deposit_ruin_stack([Treasure.of_dots(1, 2)] as Array[Treasure])
	assert_eq(g.tile_at(2).treasures.size(), 2, "the mystery treasure joined the stack")
	g.deposit_ruin_stack([Treasure.of_dots(3, 8)] as Array[Treasure])
	assert_eq(g.tile_at(2).treasures.size(), 3)
	assert_eq(g.tile_at(2).highest_dots(), 5)


func test_depositing_nothing_changes_nothing():
	var g := Factory.sand_trench(2)
	g.deposit_ruin_stack([] as Array[Treasure])
	assert_false(g.tile_at(2).is_ruin_stack)


func test_a_stack_survives_collapse_and_stays_the_bottom_tile():
	var g := Factory.sand_trench(4)
	g.deposit_ruin_stack([Treasure.of_dots(2, 5)] as Array[Treasure])
	g.collapse()
	assert_eq(g.length(), 1)
	assert_true(g.tile_at(1).is_ruin_stack)


func test_tiles_below_lists_deeper_tiles_nearest_first():
	var g := Factory.sand_trench(5)
	var below := g.tiles_below(2)
	assert_eq(below.size(), 3)
	assert_eq(below[0].depth, 3)
	assert_eq(below[2].depth, 5)
	assert_eq(g.tiles_below(5).size(), 0)


func test_clone_is_deep():
	var g := Factory.sand_trench(2)
	g.add(TrenchTile.mystery(Treasure.of_dots(3, 8)))
	var c := g.clone()
	assert_not_same(c.tile_at(3), g.tile_at(3))
	c.tile_at(3).take(c.tile_at(3).treasures[0])
	assert_true(g.tile_at(3).is_mystery())


func test_blackout_loot_on_an_empty_trench_makes_the_stack_tile():
	var g := TrenchGraph.new()
	g.deposit_ruin_stack([Treasure.of_dots(2, 5)] as Array[Treasure])
	assert_eq(g.length(), 1)
	assert_true(g.tile_at(1).is_ruin_stack)


func test_a_hazard_on_the_bottom_tile_is_kept_and_the_stack_goes_one_tile_deeper():
	for hazard in [TrenchTile.vent(), TrenchTile.coral(), TrenchTile.current(Direction.UP)]:
		var g := TrenchGraph.new()
		g.add(TrenchTile.sand())
		g.add(hazard)
		g.deposit_ruin_stack([Treasure.of_dots(2, 5)] as Array[Treasure])
		assert_eq(g.length(), 3)
		assert_true(g.tile_at(3).is_ruin_stack)
		assert_eq(g.tile_at(2), hazard)


func test_collapse_reports_where_every_tile_goes():
	var g := TrenchGraph.new()
	var kept_a := TrenchTile.mystery(Treasure.of_dots(2, 5))
	var kept_b := TrenchTile.vent()
	var gone_a := TrenchTile.sand()
	var gone_b := TrenchTile.sand()
	for tile in [gone_a, kept_a, gone_b, kept_b]:
		g.add(tile)
	var plan := g.collapse()
	assert_eq(plan.entries.size(), 4)
	assert_eq(plan.vanished().size(), 2)
	var survivors := plan.survivors()
	assert_eq([survivors[0].tile, survivors[0].from_depth, survivors[0].to_depth], [kept_a, 2, 1])
	assert_eq([survivors[1].tile, survivors[1].from_depth, survivors[1].to_depth], [kept_b, 4, 2])
	assert_eq(plan.vanished()[0].tile, gone_a)
	assert_eq(plan.vanished()[0].from_depth, 1)
	assert_eq(plan.vanished()[0].to_depth, 0)
	assert_eq(g.length(), 2)


func test_collapsing_an_empty_trench_reports_nothing():
	assert_eq(TrenchGraph.new().collapse().entries.size(), 0)


func test_req_loop_009_lost_loot_four_placement_cases():
	var pile := func() -> Array[Treasure]:
		return [Treasure.of_dots(2, 5)] as Array[Treasure]

	var plain := Factory.sand_trench(3)
	plain.deposit_ruin_stack(pile.call())
	assert_eq([plain.length(), plain.tile_at(3).is_ruin_stack], [3, true], "plain bottom")

	var hazard := Factory.trench("..v")
	hazard.deposit_ruin_stack(pile.call())
	assert_eq(hazard.length(), 4, "a hazard bottom keeps its hazard and the loot sits one tile below")
	assert_true(hazard.tile_at(3).has_vent)
	assert_true(hazard.tile_at(4).is_ruin_stack)

	var forked := TrenchGraph.new()
	forked.add(TrenchTile.sand())
	forked.add_fork([TrenchTile.sand()] as Array[TrenchTile], [TrenchTile.sand()] as Array[TrenchTile])
	var length_before := forked.length()
	forked.deposit_ruin_stack(pile.call())
	assert_eq(forked.length(), length_before + 1, "a fork bottom puts the loot below the fork")
	assert_true(forked.tile_at(forked.length()).is_ruin_stack)

	var twice := Factory.sand_trench(3)
	twice.deposit_ruin_stack(pile.call())
	twice.deposit_ruin_stack(pile.call())
	assert_eq(twice.tile_at(3).treasures.size(), 2, "two blackouts in a row share one stack")
	assert_eq(twice.length(), 3)
