extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _loop(spec: String, dives: int = 3, quota: int = 10, seed_value: int = 1) -> RunLoop:
	return RunLoop.new(Factory.trench(spec), StratumConfig.new(dives, quota), seed_value)


## Walks down to `depth`, picks up whatever is there and surfaces by hand.
func _surface_with(loop: RunLoop, loot: Array[Treasure]) -> void:
	loop.resolver.set_carried(loot)
	loop.resolver.extracted = true
	loop.end_dive()


func _bank_everything(loop: RunLoop) -> void:
	for i in loop.bench.relic_count():
		loop.bench.bank(i)
	assert_true(loop.confirm_workbench())


func test_a_new_run_waits_between_dives_with_nothing_banked():
	var loop := _loop("....")
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_eq([loop.state.archive_points, loop.state.dive_number, loop.dives_left()], [0, 0, 3])


func test_beginning_a_dive_starts_turn_one_with_its_oxygen_drain():
	var loop := _loop("....")
	assert_true(loop.begin_dive())
	assert_eq(loop.phase, RunLoop.Phase.DIVING)
	assert_eq([loop.resolver.depth, loop.resolver.o2, loop.state.dive_number, loop.dives_left()], [0, 24, 1, 2])


func test_a_dive_cannot_begin_while_one_is_running():
	var loop := _loop("....")
	loop.begin_dive()
	assert_false(loop.begin_dive())


func test_surfacing_with_relics_opens_the_salvage_press_and_banks_nothing_yet():
	var loop := _loop("....")
	loop.begin_dive()
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(1, 3)]
	_surface_with(loop, loot)
	assert_eq(loop.phase, RunLoop.Phase.WORKBENCH)
	assert_eq(loop.state.archive_points, 0, "points wait for Bank")
	assert_eq(loop.last_dive_points, 8)
	assert_eq(loop.bench.relic_count(), 2)
	assert_true(loop.resolver.carried.is_empty(), "the backpack is on the bench")


func test_surfacing_empty_handed_skips_the_workbench():
	var loop := _loop("....")
	loop.begin_dive()
	_surface_with(loop, [] as Array[Treasure])
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_null(loop.bench)


func test_confirming_banks_the_banked_relics_and_returns_to_between_dives():
	var loop := _loop("....")
	loop.begin_dive()
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(1, 3)]
	_surface_with(loop, loot)
	assert_false(loop.confirm_workbench(), "every relic needs a choice first")
	assert_eq(loop.phase, RunLoop.Phase.WORKBENCH)
	loop.bench.bank(0)
	loop.bench.melt(1)
	loop.bench.pick(1, 1)
	var card := loop.bench.picked(1)
	assert_true(loop.confirm_workbench())
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_null(loop.bench)
	assert_eq([loop.state.archive_points, loop.last_banked_points, loop.last_melted_count], [5, 5, 1])
	assert_eq(loop.state.hand.current_offer(), [card.id] as Array[String])


func test_confirm_does_nothing_outside_the_workbench():
	var loop := _loop("....")
	assert_false(loop.confirm_workbench())
	loop.begin_dive()
	assert_false(loop.confirm_workbench())


func test_the_next_dive_waits_for_the_workbench():
	var loop := _loop("....")
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(1, 2)] as Array[Treasure])
	assert_false(loop.begin_dive())
	_bank_everything(loop)
	assert_true(loop.begin_dive())
	assert_eq(loop.state.dive_number, 2)


func test_a_blackout_banks_nothing_and_skips_the_workbench():
	var loop := _loop("....")
	loop.begin_dive()
	loop.resolver.set_carried([Treasure.of_dots(3, 8)] as Array[Treasure])
	loop.resolver.blacked_out = true
	loop.end_dive()
	assert_eq(loop.state.archive_points, 0)
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_null(loop.bench)


func test_blackout_loot_waits_in_a_ruin_stack_on_the_bottom_tile():
	var loop := _loop("...5")
	loop.begin_dive()
	loop.resolver.set_carried([Treasure.of_dots(3, 8), Treasure.of_dots(1, 2)] as Array[Treasure])
	loop.resolver.blacked_out = true
	loop.end_dive()
	var bottom := loop.trench.tile_at(loop.trench.length())
	assert_true(bottom.is_lost_loot)
	assert_eq(bottom.treasures.size(), 3, "the bottom mystery joined the stack")
	assert_eq(loop.state.archive_points, 0)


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
	loop.resolver.conveyor.power_cells = 2
	loop.state.card_levels[ConveyorState.ID_TOW] = 2
	loop.state.hand.add(Tools.REVERSE_GEAR)
	_surface_with(loop, [] as Array[Treasure])
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.power_cells, 2)
	assert_eq(loop.state.level_of(ConveyorState.ID_TOW), 2)
	assert_true(loop.state.hand.has(Tools.REVERSE_GEAR))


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
	assert_eq(loop.phase, RunLoop.Phase.WORKBENCH, "the bench still opens")
	_bank_everything(loop)
	assert_eq(loop.phase, RunLoop.Phase.WON)
	assert_false(loop.begin_dive())


func test_req_loop_015_lost_last_dive_ends_the_run():
	var blackout := _loop("....", 1, 50)
	blackout.state.stratum_index = 2
	blackout.begin_dive()
	blackout.resolver.blacked_out = true
	blackout.end_dive()
	assert_eq(blackout.phase, RunLoop.Phase.LOST)
	assert_true(blackout.run_over)
	assert_false(blackout.run_won)
	assert_false(blackout.advance_stratum())
	var short := _loop("....", 1, 50)
	short.state.stratum_index = 2
	short.begin_dive()
	_surface_with(short, [Treasure.of_dots(1, 2)] as Array[Treasure])
	_bank_everything(short)
	assert_eq(short.phase, RunLoop.Phase.LOST)
	assert_true(short.run_over)
	assert_false(short.run_won)


func test_req_run_006_winning_stratum_five_wins_the_run():
	var loop := _loop("....", 1, 5)
	loop.state.stratum_index = 5
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(3, 8)] as Array[Treasure])
	_bank_everything(loop)
	assert_eq(loop.phase, RunLoop.Phase.WON)
	assert_true(loop.run_over)
	assert_true(loop.run_won)
	assert_false(loop.advance_stratum())
	var earlier := _loop("....", 1, 5)
	earlier.state.stratum_index = 4
	earlier.begin_dive()
	_surface_with(earlier, [Treasure.of_dots(3, 8)] as Array[Treasure])
	_bank_everything(earlier)
	assert_eq(earlier.phase, RunLoop.Phase.WON)
	assert_false(earlier.run_over)
	assert_true(earlier.advance_stratum())


func test_points_accumulate_across_dives_toward_the_quota():
	var loop := _loop("....", 3, 10)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(2, 4)] as Array[Treasure])
	_bank_everything(loop)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(2, 6)] as Array[Treasure])
	_bank_everything(loop)
	assert_eq(loop.state.archive_points, 10)
	assert_eq(loop.phase, RunLoop.Phase.WON)


func test_a_dive_must_be_over_before_it_is_ended():
	var loop := _loop("....")
	loop.begin_dive()
	loop.end_dive()
	assert_eq(loop.phase, RunLoop.Phase.DIVING)
	assert_eq(loop.state.archive_points, 0)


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
	loop.state.starting_belt = ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slots.size(), 3)
	_surface_with(loop, [] as Array[Treasure])
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))


# --- quota edges with the real numbers --------------------------------------------------

func _surface_with_points(level: StratumConfig, points: int) -> RunLoop:
	var loop := RunLoop.new(Factory.trench("...."), level, 1)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, points)] as Array[Treasure])
	_bank_everything(loop)
	return loop


func test_a_level_is_won_at_exactly_its_quota_and_not_one_point_short():
	for dives in [2, 3, 4]:
		var quota := StratumConfig.quota_for_dives(dives)
		var level := StratumConfig.new(dives, quota)
		assert_eq(_surface_with_points(level, quota).phase, RunLoop.Phase.WON, "%d dives at %d" % [dives, quota])
		var short := _surface_with_points(level, quota - 1)
		assert_ne(short.phase, RunLoop.Phase.WON, "%d dives at %d" % [dives, quota - 1])


func test_the_last_dive_short_of_the_quota_loses_and_exactly_at_it_wins():
	var level := StratumConfig.for_level(2)
	var loop := RunLoop.new(Factory.trench("...."), level, 1)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, 10)] as Array[Treasure])
	_bank_everything(loop)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(5, 9)] as Array[Treasure])
	_bank_everything(loop)
	assert_eq(loop.state.archive_points, 19)
	assert_eq(loop.phase, RunLoop.Phase.LOST, "19 of 20 on the last dive")


# --- the press changes how points arrive, not the quota rule ----------------------------

func test_melting_the_only_relic_on_the_last_dive_can_lose_the_level():
	var loop := _loop("....", 1, 5)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(3, 8)] as Array[Treasure])
	loop.bench.melt(0)
	loop.bench.pick(0, 0)
	assert_true(loop.confirm_workbench())
	assert_eq(loop.state.archive_points, 0)
	assert_eq(loop.phase, RunLoop.Phase.LOST)


func test_banking_just_enough_and_melting_the_rest_still_wins():
	var loop := _loop("....", 1, 8)
	loop.begin_dive()
	_surface_with(loop, [Treasure.of_dots(3, 8), Treasure.of_dots(2, 4)] as Array[Treasure])
	loop.bench.bank(0)
	loop.bench.melt(1)
	loop.bench.pick(1, 0)
	loop.confirm_workbench()
	assert_eq(loop.phase, RunLoop.Phase.WON)


func test_a_blackout_on_the_last_dive_below_the_quota_loses_without_a_workbench():
	var loop := _loop("....", 1, 5)
	loop.begin_dive()
	loop.resolver.set_carried([Treasure.of_dots(3, 8)] as Array[Treasure])
	loop.resolver.blacked_out = true
	loop.end_dive()
	assert_eq(loop.phase, RunLoop.Phase.LOST)
	assert_null(loop.bench)
	assert_eq(loop.last_outcome, TurnResolver.OUTCOME_BLACKOUT)


func test_a_mid_level_blackout_continues_to_the_next_dive():
	var loop := _loop("....", 3, 20)
	loop.begin_dive()
	loop.resolver.blacked_out = true
	loop.end_dive()
	assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
	assert_true(loop.begin_dive())


func test_req_loop_013_three_dive_stratum_runs_in_order():
	var loop := _loop("....", 3, 99)
	var dive_numbers: Array[int] = []
	for i in 3:
		assert_eq(loop.phase, RunLoop.Phase.BETWEEN)
		assert_true(loop.begin_dive())
		dive_numbers.append(loop.state.dive_number)
		loop.resolver.blacked_out = true
		loop.end_dive()
	assert_eq(dive_numbers, [1, 2, 3])
	assert_eq(loop.phase, RunLoop.Phase.LOST)
	assert_false(loop.begin_dive(), "no fourth dive")


func _won_on_stratum(index: int) -> RunLoop:
	var loop := _loop("....")
	loop.state.run_seed = 11
	loop.state.stratum_index = index
	loop.phase = RunLoop.Phase.WON
	return loop


func test_req_loop_012_new_stratum_has_no_lost_loot():
	var loop := _won_on_stratum(1)
	loop.trench.deposit_lost_loot([Treasure.of_dots(2, 5)] as Array[Treasure])
	assert_true(loop.trench.tile_at(loop.trench.length()).is_lost_loot)
	assert_true(loop.advance_stratum())
	for tile in loop.trench.all_tiles():
		assert_false(tile.is_lost_loot)
	assert_eq(loop.state.stratum_index, 2)
	assert_eq(loop.trench.length(), StratumTable.at(2).depth)


func test_req_belt_009_power_cells_reset_at_new_stratum():
	var loop := _won_on_stratum(1)
	loop.resolver.conveyor.power_cells = 2
	assert_true(loop.advance_stratum())
	assert_eq(loop.resolver.conveyor.power_cells, 0)
	assert_true(loop.begin_dive())
	assert_eq(loop.resolver.conveyor.power_cells, 0, "dive 1 of the new stratum still has 0")


func test_req_run_003_lasting_upgrades_carry_to_next_stratum():
	var loop := _won_on_stratum(1)
	loop.state.max_o2_bonus = 3
	loop.state.power_cell_slot_bonus = 1
	loop.state.card_levels[ConveyorState.ID_SONAR] = RunState.LEVEL_II
	loop.state.hand.add(Tools.SPARE_TANK)
	loop.resolver.conveyor.power_cells = 2
	assert_true(loop.advance_stratum())
	assert_eq(loop.state.max_o2(), 28)
	assert_eq(loop.state.max_power_cells(), ConveyorState.BASE_MAX_POWER_CELLS + 1)
	assert_eq(loop.state.level_of(ConveyorState.ID_SONAR), RunState.LEVEL_II)
	assert_eq(loop.state.hand.tools.size(), 0)
	assert_eq(loop.resolver.conveyor.power_cells, 0)
