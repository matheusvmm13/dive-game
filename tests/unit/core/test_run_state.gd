extends GutTest

# Locked rules §1, §4: levels, Research Points, suit stats.

func test_a_level_gives_x_dives_to_reach_a_quota():
	var level := LevelConfig.new(3, 30)
	assert_eq([level.dives, level.quota], [3, 30])


func test_levels_allow_between_two_and_four_dives():
	for seed_value in 30:
		var level := LevelConfig.for_seed(seed_value)
		assert_true(level.dives >= 2 and level.dives <= 4, "seed %d" % seed_value)
		assert_true(level.quota > 0)
	var seen := {}
	for seed_value in 30:
		seen[LevelConfig.for_seed(seed_value).dives] = true
	assert_eq(seen.size(), 3, "all of 2, 3 and 4 occur")


func test_more_dives_ask_for_a_higher_quota():
	assert_true(LevelConfig.quota_for_dives(4) > LevelConfig.quota_for_dives(3))
	assert_true(LevelConfig.quota_for_dives(3) > LevelConfig.quota_for_dives(2))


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
