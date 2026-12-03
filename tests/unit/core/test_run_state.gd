extends GutTest

# Locked rules §1, §4: levels, Archive Points, suit stats.

func test_a_level_gives_x_dives_to_reach_a_quota():
	var level := StratumConfig.new(3, 30)
	assert_eq([level.dives, level.quota], [3, 30])


func test_more_dives_ask_for_a_strictly_higher_quota():
	assert_gt(StratumConfig.quota_for_dives(3), StratumConfig.quota_for_dives(2))
	assert_gt(StratumConfig.quota_for_dives(4), StratumConfig.quota_for_dives(3))


func test_a_dive_count_outside_two_to_four_is_clamped_for_the_quota():
	assert_eq(StratumConfig.quota_for_dives(1), 20)
	assert_eq(StratumConfig.quota_for_dives(0), 20)
	assert_eq(StratumConfig.quota_for_dives(9), 44)


func test_free_levels_cycle_three_four_then_two_dives_by_level_index():
	var dives: Array[int] = []
	for index in 7:
		dives.append(StratumConfig.for_level(index).dives)
	assert_eq(dives, [3, 4, 2, 3, 4, 2, 3] as Array[int])
	assert_eq(StratumConfig.DIVE_CYCLE, [3, 4, 2] as Array[int])


func test_every_level_uses_two_to_four_dives_and_the_matching_quota():
	for index in 12:
		var level := StratumConfig.for_level(index)
		assert_true(level.dives >= StratumConfig.MIN_DIVES and level.dives <= StratumConfig.MAX_DIVES, "level %d" % index)
		assert_eq(level.quota, StratumConfig.quota_for_level(level.dives, level.depth), "level %d" % index)


func test_the_first_free_level_is_the_friendly_three_dive_ten_tile_one():
	var first := StratumConfig.for_level(0)
	assert_eq([first.dives, first.quota, first.depth], [3, 27, 10])


func test_a_negative_level_index_wraps_instead_of_failing():
	assert_eq(StratumConfig.for_level(-1).dives, StratumConfig.for_level(2).dives)


func test_no_level_can_be_won_by_one_dive_alone_on_the_per_dive_numbers():
	assert_gt(StratumConfig.quota_for_dives(StratumConfig.MIN_DIVES), StratumConfig.BEST_MODELED_DIVE)
	assert_eq(StratumConfig.BEST_MODELED_DIVE, 16)


func test_a_new_run_starts_with_the_locked_suit_stats():
	var state := RunState.new()
	assert_eq(state.archive_points, 0)
	assert_eq(state.max_o2(), 25)
	assert_eq(state.max_power_cells(), 3)
	assert_eq(state.level_of(ConveyorState.ID_TOW), 1)
	assert_true(state.modules.is_empty())


func test_suit_stat_boosts_raise_max_oxygen_and_battery_slots():
	var state := RunState.new()
	state.max_o2_bonus = 3
	state.power_cell_slot_bonus = 1
	assert_eq(state.max_o2(), 28)
	assert_eq(state.max_power_cells(), 4)


func test_upgraded_cards_are_remembered_and_counted():
	var state := RunState.new()
	state.card_levels[ConveyorState.ID_SONAR] = 2
	assert_eq(state.level_of(ConveyorState.ID_SONAR), 2)
	assert_eq(state.upgraded_card_count(), 1)


func test_clone_is_independent():
	var state := RunState.new()
	state.archive_points = 9
	state.modules.append("TitaniumFins")
	state.hand.add(Tools.REVERSE_GEAR)
	var c := state.clone()
	c.archive_points = 0
	c.modules.clear()
	c.hand.remove(Tools.REVERSE_GEAR)
	assert_eq(state.archive_points, 9)
	assert_true(state.has_module("TitaniumFins"))
	assert_true(state.hand.has(Tools.REVERSE_GEAR))


func test_a_run_uses_the_full_belt_unless_it_starts_with_a_special_one():
	var run := RunState.new()
	assert_eq(run.belt_order(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))
	run.starting_belt = ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
	assert_eq(run.belt_order(), ConveyorState.strings(ConveyorState.TUTORIAL_ORDER))


func test_the_starting_belt_is_cloned():
	var run := RunState.new()
	run.starting_belt = ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
	var copy := run.clone()
	copy.starting_belt.clear()
	assert_eq(run.starting_belt.size(), 3)


func test_a_dive_starts_with_the_runs_belt():
	var tr := TurnResolver.new()
	tr.run.starting_belt = ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
	tr.start_dive()
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings(ConveyorState.TUTORIAL_ORDER))


# --- early depth ramp -------------------------------------------------------------------------

func test_free_levels_ramp_the_trench_depth_ten_fourteen_then_eighteen():
	var depths: Array[int] = []
	for index in 6:
		depths.append(StratumConfig.for_level(index).depth)
	assert_eq(depths, [10, 14, 18, 18, 18, 18] as Array[int])
	assert_eq(StratumConfig.DEPTH_RAMP, [10, 14, 18] as Array[int])


func test_the_depth_follows_the_same_level_index_as_the_dive_cycle_but_does_not_cycle():
	assert_eq([StratumConfig.for_level(0).dives, StratumConfig.for_level(0).depth], [3, 10])
	assert_eq([StratumConfig.for_level(1).dives, StratumConfig.for_level(1).depth], [4, 14])
	assert_eq([StratumConfig.for_level(2).dives, StratumConfig.for_level(2).depth], [2, 18])
	assert_eq([StratumConfig.for_level(3).dives, StratumConfig.for_level(3).depth], [3, 18], "dive cycle repeats, depth stays full")


func test_the_ramp_leaves_the_quota_formula_alone_except_where_the_trench_cannot_pay_it():
	for index in range(1, 8):
		var level := StratumConfig.for_level(index)
		assert_eq(level.quota, 12 * level.dives - 4, "level %d" % index)
	assert_eq(StratumConfig.for_level(0).quota, 27, "the ten-tile level holds too little loot for 32")


func test_the_quota_never_exceeds_the_cap_for_its_depth():
	assert_eq(StratumConfig.DEPTH_QUOTA_CAP, {10: 27, 14: 44, 18: 74})
	assert_eq(StratumConfig.quota_for_level(3, 10), 27)
	assert_eq(StratumConfig.quota_for_level(3, 14), 32, "the cap only bites when the formula asks for more")
	assert_eq(StratumConfig.quota_for_level(4, 14), 44)
	assert_eq(StratumConfig.quota_for_level(4, 18), 44)
	assert_eq(StratumConfig.quota_for_level(4, 10), 27)
	assert_eq(StratumConfig.quota_for_level(3, 99), 32, "a depth off the ramp is uncapped")


func test_the_capped_quota_is_still_a_real_target_not_a_giveaway():
	assert_gt(StratumConfig.for_level(0).quota, StratumConfig.BEST_MODELED_DIVE, "no level is won on dive 1")


func test_a_hand_built_level_defaults_to_the_full_depth():
	assert_eq(StratumConfig.new(3, 32).depth, ChunkAssembler.LENGTH)
	assert_eq(StratumConfig.new(3, 32, 10).depth, 10)


func test_a_negative_level_index_uses_the_first_ramp_step():
	assert_eq(StratumConfig.depth_for_level(-3), 10)


func test_req_run_001_five_strata_in_order():
	var rows := StratumTable.all()
	assert_eq(rows.size(), 5)
	assert_eq(StratumTable.NAMES, ["Shallows", "Streets", "Tunnels", "Foundations", "Vault"])
	assert_eq(StratumTable.DEPTHS, [10, 14, 18, 18, 18])
	assert_eq(StratumTable.DIVES, [3, 3, 3, 4, 4])
	assert_eq(StratumTable.QUOTAS, [27, 32, 32, 44, 44])
	for i in rows.size():
		assert_eq(rows[i].stratum_name, StratumTable.NAMES[i])
		assert_eq([rows[i].index, rows[i].depth, rows[i].dives, rows[i].quota], [i + 1, StratumTable.DEPTHS[i], StratumTable.DIVES[i], StratumTable.QUOTAS[i]])
		assert_false(rows[i].story_beat.is_empty())


func test_req_run_002_quota_is_stratum_data_and_ap_resets():
	var run := RunState.new()
	run.run_seed = 7
	run.begin_stratum(1)
	assert_eq(run.level.quota, 27)
	run.archive_points = 15
	run.begin_stratum(2)
	assert_eq(run.archive_points, 0, "stratum 2 starts at 0 toward its quota")
	assert_eq(run.level.quota, 32)
	assert_eq(run.run_ap, 15)
	assert_eq(run.total_ap(), 15)
	assert_eq(run.stratum_index, 2)
	assert_eq(run.dive_number, 0)


func test_req_run_005_run_seed_gives_same_five_trenches():
	var first := _five_trenches(7)
	var second := _five_trenches(7)
	var other := _five_trenches(8)
	assert_eq(first, second)
	assert_ne(first[0], other[0])
	var seeds: Array[int] = []
	for n in 5:
		seeds.append(StratumTable.stratum_seed(7, n + 1))
	assert_eq(seeds, [36, 37, 38, 39, 40])


func _five_trenches(run_seed: int) -> Array[String]:
	var signatures: Array[String] = []
	for n in StratumTable.count():
		signatures.append(_trench_signature(StratumTable.trench_for(run_seed, n + 1)))
	return signatures


func _trench_signature(graph: TrenchGraph) -> String:
	var parts: PackedStringArray = []
	for tile in graph.all_tiles():
		var bits: PackedStringArray = []
		for relic in tile.treasures:
			bits.append("%s:%d:%d" % [relic.relic_id, relic.dots, relic.points])
		parts.append("%s|%s|%s|%s" % [str(tile.empty_sand), str(tile.has_coral), str(tile.current_dir), ",".join(bits)])
	return "\n".join(parts)
