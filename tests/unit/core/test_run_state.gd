extends GutTest

# Locked rules §1, §4: levels, Research Points, suit stats.

func test_a_level_gives_x_dives_to_reach_a_quota():
	var level := LevelConfig.new(3, 30)
	assert_eq([level.dives, level.quota], [3, 30])


func test_the_quota_is_twelve_per_dive_minus_four():
	assert_eq(LevelConfig.quota_for_dives(2), 20)
	assert_eq(LevelConfig.quota_for_dives(3), 32)
	assert_eq(LevelConfig.quota_for_dives(4), 44)


func test_more_dives_ask_for_a_strictly_higher_quota():
	assert_gt(LevelConfig.quota_for_dives(3), LevelConfig.quota_for_dives(2))
	assert_gt(LevelConfig.quota_for_dives(4), LevelConfig.quota_for_dives(3))


func test_a_dive_count_outside_two_to_four_is_clamped_for_the_quota():
	assert_eq(LevelConfig.quota_for_dives(1), 20)
	assert_eq(LevelConfig.quota_for_dives(0), 20)
	assert_eq(LevelConfig.quota_for_dives(9), 44)


func test_free_levels_cycle_three_four_then_two_dives_by_level_index():
	var dives: Array[int] = []
	for index in 7:
		dives.append(LevelConfig.for_level(index).dives)
	assert_eq(dives, [3, 4, 2, 3, 4, 2, 3] as Array[int])
	assert_eq(LevelConfig.DIVE_CYCLE, [3, 4, 2] as Array[int])


func test_every_level_uses_two_to_four_dives_and_the_matching_quota():
	for index in 12:
		var level := LevelConfig.for_level(index)
		assert_true(level.dives >= LevelConfig.MIN_DIVES and level.dives <= LevelConfig.MAX_DIVES, "level %d" % index)
		assert_eq(level.quota, LevelConfig.quota_for_dives(level.dives), "level %d" % index)


func test_the_first_free_level_is_the_friendly_three_dive_one():
	var first := LevelConfig.for_level(0)
	assert_eq([first.dives, first.quota], [3, 32])


func test_a_negative_level_index_wraps_instead_of_failing():
	assert_eq(LevelConfig.for_level(-1).dives, LevelConfig.for_level(2).dives)


func test_no_level_can_be_won_by_one_dive_alone_on_the_per_dive_numbers():
	assert_gt(LevelConfig.quota_for_dives(LevelConfig.MIN_DIVES), LevelConfig.BEST_MODELED_DIVE)
	assert_eq(LevelConfig.BEST_MODELED_DIVE, 16)


func test_a_new_run_starts_with_the_locked_suit_stats():
	var state := RunState.new()
	assert_eq(state.research_points, 0)
	assert_eq(state.max_o2(), 25)
	assert_eq(state.max_batteries(), 3)
	assert_eq(state.level_of(ConveyorState.ID_TOW), 1)
	assert_true(state.modules.is_empty())


func test_suit_stat_boosts_raise_max_oxygen_and_battery_slots():
	var state := RunState.new()
	state.max_o2_bonus = 3
	state.battery_slot_bonus = 1
	assert_eq(state.max_o2(), 28)
	assert_eq(state.max_batteries(), 4)


func test_upgraded_cards_are_remembered_and_counted():
	var state := RunState.new()
	state.card_levels[ConveyorState.ID_SONAR] = 2
	assert_eq(state.level_of(ConveyorState.ID_SONAR), 2)
	assert_eq(state.upgraded_card_count(), 1)


func test_clone_is_independent():
	var state := RunState.new()
	state.research_points = 9
	state.modules.append(SuitModules.TITANIUM_FINS)
	state.hand.add(Gadgets.REVERSE_GEAR)
	var c := state.clone()
	c.research_points = 0
	c.modules.clear()
	c.hand.remove(Gadgets.REVERSE_GEAR)
	assert_eq(state.research_points, 9)
	assert_true(state.has_module(SuitModules.TITANIUM_FINS))
	assert_true(state.hand.has(Gadgets.REVERSE_GEAR))


func test_a_run_uses_the_full_belt_unless_it_starts_with_a_special_one():
	var run := RunState.new()
	assert_eq(run.belt_order(), ConveyorState.DEFAULT_ORDER)
	run.starting_belt = ConveyorState.TUTORIAL_ORDER.duplicate()
	assert_eq(run.belt_order(), ConveyorState.TUTORIAL_ORDER)


func test_the_starting_belt_is_cloned():
	var run := RunState.new()
	run.starting_belt = ConveyorState.TUTORIAL_ORDER.duplicate()
	var copy := run.clone()
	copy.starting_belt.clear()
	assert_eq(run.starting_belt.size(), 3)


func test_a_dive_starts_with_the_runs_belt():
	var tr := TurnResolver.new()
	tr.run.starting_belt = ConveyorState.TUTORIAL_ORDER.duplicate()
	tr.start_dive()
	assert_eq(tr.conveyor.slot_names(), ConveyorState.TUTORIAL_ORDER)
