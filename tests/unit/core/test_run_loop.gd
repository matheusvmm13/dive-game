extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _loop(spec: String, dives: int = 3, quota: int = 10, seed_value: int = 1) -> RunLoop:
	return RunLoop.new(Factory.trench(spec), LevelConfig.new(dives, quota), seed_value)


## Walks down to `depth`, picks up whatever is there and surfaces by hand.
func _surface_with(loop: RunLoop, loot: Array[Treasure]) -> void:
	loop.resolver.set_carried(loot)
	loop.resolver.extracted = true
	loop.end_dive()


func test_a_new_run_waits_between_dives_with_nothing_banked():
	var loop := _loop("....")
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_eq([loop.state.research_points, loop.state.dive_number, loop.dives_left()], [0, 0, 3])


func test_beginning_a_dive_starts_turn_one_with_its_oxygen_drain():
	var loop := _loop("....")
	assert_true(loop.begin_dive())
	assert_eq(loop.phase, RunLoop.Phase.DIVING)
	assert_eq([loop.resolver.depth, loop.resolver.o2, loop.state.dive_number, loop.dives_left()], [0, 24, 1, 2])


func test_a_dive_cannot_begin_while_one_is_running():
	var loop := _loop("....")
	loop.begin_dive()
	assert_false(loop.begin_dive())


func test_surfacing_banks_the_carried_points_and_opens_a_reward_draft():
	var loop := _loop("....")
	loop.begin_dive()
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(1, 3)]
	_surface_with(loop, loot)
	assert_eq(loop.state.research_points, 8)
	assert_eq(loop.last_dive_points, 8)
	assert_eq(loop.phase, RunLoop.Phase.DRAFT)
	assert_eq(loop.draft.size(), 3)
	assert_eq(RewardDraft.band_for(loop.last_dive_points), RewardDraft.Band.RARE)


func test_choosing_a_reward_applies_it_and_returns_to_between_dives():
	var loop := _loop("....")
	loop.begin_dive()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2)]
	_surface_with(loop, loot)
	var card := loop.draft[1]
	assert_false(loop.choose_reward(3))
	assert_eq(loop.phase, RunLoop.Phase.DRAFT, "a bad index changes nothing")
	assert_true(loop.choose_reward(1))
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_true(loop.draft.is_empty())
	assert_eq(loop.state.hand.current_offer(), [card.id] as Array[String])


func test_the_next_dive_waits_for_the_reward_pick():
	var loop := _loop("....")
	loop.begin_dive()
	_surface_with(loop, [] as Array[Treasure])
	assert_false(loop.begin_dive())
	loop.choose_reward(0)
	assert_true(loop.begin_dive())
	assert_eq(loop.state.dive_number, 2)


func test_a_blackout_banks_nothing_and_skips_the_draft():
	var loop := _loop("....")
	loop.begin_dive()
	loop.resolver.set_carried([Treasure.of_dots(3, 8)] as Array[Treasure])
	loop.resolver.blacked_out = true
	loop.end_dive()
	assert_eq(loop.state.research_points, 0)
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_true(loop.draft.is_empty())


func test_blackout_loot_waits_in_a_ruin_stack_on_the_bottom_tile():
	var loop := _loop("...5")
	loop.begin_dive()
	loop.resolver.set_carried([Treasure.of_dots(3, 8), Treasure.of_dots(1, 2)] as Array[Treasure])
	loop.resolver.blacked_out = true
	loop.end_dive()
	var bottom := loop.trench.tile_at(loop.trench.length())
	assert_true(bottom.is_ruin_stack)
	assert_eq(bottom.treasures.size(), 3, "the bottom mystery joined the stack")
	assert_eq(loop.state.research_points, 0)


func test_empty_sand_vanishes_between_dives_and_the_rest_slides_up():
	var loop := _loop("..1.>.")
	loop.begin_dive()
	_surface_with(loop, [] as Array[Treasure])
	assert_eq(loop.trench.length(), 2)
	assert_true(loop.trench.tile_at(1).is_mystery())
	assert_eq(loop.trench.tile_at(2).current_dir, Direction.DOWN)


func test_coral_that_was_smashed_stays_smashed_and_then_vanishes_as_sand():
	var loop := _loop("c1")
	loop.begin_dive()
	loop.resolver.trench.tile_at(1).smash()
	_surface_with(loop, [] as Array[Treasure])
	assert_eq(loop.trench.length(), 1)


func test_batteries_the_hand_and_upgrades_carry_to_the_next_dive():
	var loop := _loop("....")
	loop.begin_dive()
	loop.resolver.conveyor.batteries = 2
	loop.state.card_levels[ConveyorState.ID_TOW] = 2
	loop.state.hand.add(Gadgets.REVERSE_GEAR)
	_surface_with(loop, [] as Array[Treasure])
	loop.choose_reward(0)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.batteries, 2)
	assert_eq(loop.state.level_of(ConveyorState.ID_TOW), 2)
	assert_true(loop.state.hand.has(Gadgets.REVERSE_GEAR))


func test_per_dive_gadget_effects_end_with_the_dive():
	var loop := _loop("...5")
	loop.begin_dive()
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5)]
	loot[0].weightless = true
	loot[0].o2_free = true
	loop.resolver.set_carried(loot)
	loop.resolver.blacked_out = true
	loop.end_dive()
	loop.begin_dive()
	var stack_tile := loop.trench.tile_at(loop.trench.length())
	assert_false(stack_tile.treasures[0].weightless)
	assert_false(stack_tile.treasures[0].o2_free)


func test_reaching_the_quota_wins_the_level_even_with_dives_to_spare():
	var loop := _loop("....", 3, 10)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, 20)] as Array[Treasure])
	assert_eq(loop.phase, RunLoop.Phase.DRAFT, "the draft still happens")
	loop.choose_reward(0)
	assert_eq(loop.phase, RunLoop.Phase.WON)
	assert_false(loop.begin_dive())


func test_running_out_of_dives_below_the_quota_loses_the_level():
	var loop := _loop("....", 2, 50)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(1, 2)] as Array[Treasure])
	loop.choose_reward(0)
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	loop.begin_dive()
	loop.resolver.blacked_out = true
	loop.end_dive()
	assert_eq(loop.phase, RunLoop.Phase.LOST)


func test_points_accumulate_across_dives_toward_the_quota():
	var loop := _loop("....", 3, 10)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(2, 4)] as Array[Treasure])
	loop.choose_reward(0)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(2, 6)] as Array[Treasure])
	loop.choose_reward(0)
	assert_eq(loop.state.research_points, 10)
	assert_eq(loop.phase, RunLoop.Phase.WON)


func test_a_dive_must_be_over_before_it_is_ended():
	var loop := _loop("....")
	loop.begin_dive()
	loop.end_dive()
	assert_eq(loop.phase, RunLoop.Phase.DIVING)
	assert_eq(loop.state.research_points, 0)


func test_gadgets_drawn_during_a_dive_reach_the_hand_through_the_runs_deck():
	var loop := _loop("..4")
	loop.state.card_levels[ConveyorState.ID_SALVAGE] = 2
	loop.begin_dive()
	loop.resolver.depth = 3
	SalvageCard.play_pickup(loop.resolver, 2)
	assert_eq(loop.state.hand.current_offer().size(), 1)


func test_the_collapse_between_dives_is_remembered_for_the_ui():
	var loop := _loop("..1.>.")
	assert_null(loop.last_collapse)
	loop.begin_dive()
	_surface_with(loop, [] as Array[Treasure])
	assert_eq(loop.last_collapse.survivors().size(), 2)
	assert_eq(loop.last_collapse.vanished().size(), 4)


func test_a_special_starting_belt_applies_to_the_first_dive_only():
	var loop := _loop("....1", 3, 99)
	loop.state.starting_belt = ConveyorState.TUTORIAL_ORDER.duplicate()
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slots.size(), 3)
	_surface_with(loop, [] as Array[Treasure])
	loop.choose_reward(0)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


# --- quota edges with the real numbers --------------------------------------------------

func _surface_with_points(level: LevelConfig, points: int) -> RunLoop:
	var loop := RunLoop.new(Factory.trench("...."), level, 1)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, points)] as Array[Treasure])
	loop.choose_reward(0)
	return loop


func test_a_level_is_won_at_exactly_its_quota_and_not_one_point_short():
	for dives in [2, 3, 4]:
		var quota := LevelConfig.quota_for_dives(dives)
		var level := LevelConfig.new(dives, quota)
		assert_eq(_surface_with_points(level, quota).phase, RunLoop.Phase.WON, "%d dives at %d" % [dives, quota])
		var short := _surface_with_points(level, quota - 1)
		assert_ne(short.phase, RunLoop.Phase.WON, "%d dives at %d" % [dives, quota - 1])


func test_the_last_dive_short_of_the_quota_loses_and_exactly_at_it_wins():
	var level := LevelConfig.for_level(2)
	var loop := RunLoop.new(Factory.trench("...."), level, 1)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, 10)] as Array[Treasure])
	loop.choose_reward(0)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, 9)] as Array[Treasure])
	loop.choose_reward(0)
	assert_eq(loop.state.research_points, 19)
	assert_eq(loop.phase, RunLoop.Phase.LOST, "19 of 20 on the last dive")
