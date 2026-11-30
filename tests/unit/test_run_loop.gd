extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _loop(rows: int = 6) -> RunLoop:
	return RunLoop.new(Factory.straight(rows))


func test_begin_dive_starts_the_first_dive_at_the_submarine():
	var run := _loop()
	assert_true(run.begin_dive())
	assert_eq(run.state.dive_number, 1)
	assert_true(run.state.dive_active)
	assert_eq(run.resolver.depth, 0)
	assert_eq(run.resolver.o2, TurnResolver.MAX_O2)


func test_cannot_begin_a_dive_while_one_is_active():
	var run := _loop()
	run.begin_dive()
	assert_false(run.begin_dive())
	assert_eq(run.state.dive_number, 1)


func test_end_dive_does_nothing_while_the_diver_is_still_in_the_trench():
	var run := _loop()
	run.begin_dive()
	run.resolver.depth = 3
	run.resolver.set_carried(Factory.weighted(2))
	assert_eq(run.end_dive(), TurnResolver.OUTCOME_OK)
	assert_true(run.state.dive_active)
	assert_eq(run.resolver.carried.size(), 2)


func test_extract_banks_the_points_of_everything_carried():
	var run := _loop()
	run.begin_dive()
	run.resolver.set_carried([Treasure.of_tier(2, 8), Treasure.of_tier(3, 13)] as Array[Treasure])
	run.resolver.resolve_arrival_at_sub()
	assert_eq(run.end_dive(), TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(run.state.banked_points, 21)
	assert_true(run.resolver.carried.is_empty())
	assert_false(run.state.dive_active)


func test_blackout_drops_loot_on_the_ruin_stack_and_keeps_banked_points():
	var run := _loop(6)
	run.state.banked_points = 10
	run.begin_dive()
	run.resolver.depth = 4
	run.resolver.o2 = 1
	run.resolver.set_carried([Treasure.of_tier(3, 13), Treasure.of_tier(2, 8)] as Array[Treasure])
	assert_eq(run.resolver.apply_oxygen_drain(), TurnResolver.OUTCOME_BLACKOUT)
	assert_eq(run.end_dive(), TurnResolver.OUTCOME_BLACKOUT)
	assert_eq(run.state.banked_points, 10, "banked points are safe")
	assert_true(run.resolver.carried.is_empty())
	var stack := run.resolver.trench.tile_at(7, [])
	assert_true(stack.is_ruin_stack)
	assert_eq(stack.treasures[0].points, 13)


func test_collapse_runs_after_dives_one_and_two_but_not_after_three():
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.plain())
	g.add_row(TrenchTile.empty())
	g.add_row(TrenchTile.empty())
	g.add_row(TrenchTile.empty())
	g.add_row(TrenchTile.empty())
	g.add_row(TrenchTile.plain())
	var run := RunLoop.new(g)
	run.begin_dive()
	run.resolver.resolve_arrival_at_sub()
	run.end_dive()
	assert_eq(g.length([]), 2, "dive 1 ends: empty sand collapses")
	g.add_row(TrenchTile.empty())
	run.begin_dive()
	run.resolver.resolve_arrival_at_sub()
	run.end_dive()
	assert_eq(g.length([]), 2, "dive 2 ends: collapses again")
	g.add_row(TrenchTile.empty())
	run.begin_dive()
	run.resolver.resolve_arrival_at_sub()
	run.end_dive()
	assert_eq(g.length([]), 3, "dive 3 ends: no collapse")


func test_run_is_complete_after_three_dives():
	var run := _loop()
	for _i in 3:
		assert_false(run.is_complete())
		assert_true(run.begin_dive())
		run.resolver.resolve_arrival_at_sub()
		run.end_dive()
	assert_true(run.is_complete())
	assert_false(run.begin_dive(), "no fourth dive")


func test_batteries_carry_over_between_dives():
	var run := _loop()
	run.begin_dive()
	run.resolver.conveyor.batteries = 3
	run.resolver.resolve_arrival_at_sub()
	run.end_dive()
	run.begin_dive()
	assert_eq(run.resolver.conveyor.batteries, 3)
