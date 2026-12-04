extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

var _screens: Array = []
var _turns: Array = []


func _session(seed_value: int = 3) -> GameSession:
	var s := GameSession.new(seed_value)
	_screens = []
	_turns = []
	s.screen_changed.connect(func(screen: int) -> void: _screens.append(screen))
	s.turn_resolved.connect(func(report: TurnReport, cues: Array[int]) -> void: _turns.append([report.legal, cues]))
	return s


func _surface(s: GameSession, points_loot: Array[Treasure] = []) -> void:
	s.resolver().set_carried(points_loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()


func _blackout(s: GameSession, loot: Array[Treasure] = []) -> void:
	s.resolver().set_carried(loot)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()


func test_a_session_starts_diving_with_the_first_turns_drain_paid():
	var s := _session()
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq([s.resolver().depth, s.resolver().o2, s.run.state.dive_number], [0, 24, 1])
	assert_eq([s.level_index, s.run.state.level.dives, s.run.state.level.quota], [0, 3, 27])


func test_the_same_seed_gives_the_same_level_and_trench():
	var a := GameSession.new(11)
	var b := GameSession.new(11)
	assert_eq(a.run.state.level.dives, b.run.state.level.dives)
	assert_eq(a.run.trench.length(), b.run.trench.length())


func test_a_committed_turn_announces_its_report_and_cues():
	var s := _session()
	s.planner.tap_card(5)
	var destination: TurnPlanner.Destination = s.planner.destinations()[0]
	var report := s.tap_destination(destination)
	assert_true(report.legal)
	assert_eq(_turns.size(), 1)
	assert_true(_turns[0][0])
	assert_true((_turns[0][1] as Array).has(FeedbackCues.SHIFT))


func test_a_refused_play_announces_a_denied_cue_and_changes_nothing():
	var s := _session()
	s.planner.tap_card(3)
	var report := s.confirm()
	assert_false(report.legal)
	assert_eq(_turns[0][1], [FeedbackCues.DENIED])
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


func test_surfacing_with_relics_opens_the_salvage_press_and_banks_nothing_yet():
	var s := _session()
	_surface(s, [Treasure.of_dots(2, 5), Treasure.of_dots(1, 3)] as Array[Treasure])
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	assert_eq(s.last_dive.outcome, TurnResolver.OUTCOME_EXTRACTED)
	assert_eq([s.last_dive.points_hauled, s.last_dive.points_banked, s.last_dive.points_lost], [8, 0, 0])
	assert_eq(s.run.state.archive_points, 0)
	assert_true(s.has_bench())
	assert_eq(s.bench().relic_count(), 2)


func test_surfacing_empty_handed_goes_straight_to_the_intermission():
	var s := _session()
	s.run.state.level = StratumConfig.new(3, 99)
	_surface(s)
	assert_eq(s.screen, GameSession.SCREEN_INTERMISSION)
	assert_false(s.has_bench())
	assert_true(s.continue_from_intermission())


func test_confirming_the_press_banks_and_starts_the_next_dive():
	var s := _session()
	s.run.state.level = StratumConfig.new(3, 99)
	_surface(s, [Treasure.of_dots(2, 5), Treasure.of_dots(1, 3)] as Array[Treasure])
	assert_false(s.confirm_workbench(), "nothing is decided yet")
	assert_true(s.bank_relic(0))
	assert_true(s.melt_relic(1))
	assert_false(s.confirm_workbench(), "the melt still needs a pick")
	assert_true(s.pick_melt(1, 0))
	assert_true(s.confirm_workbench())
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq([s.run.state.dive_number, s.resolver().o2, s.resolver().depth], [2, 24, 0])
	assert_eq([s.last_dive.points_banked, s.last_dive.relics_melted, s.level_melted], [5, 1, 1])
	assert_eq(s.run.state.archive_points, 5)
	assert_false(s.confirm_workbench(), "the press is closed")


func test_workbench_calls_are_refused_away_from_the_workbench():
	var s := _session()
	assert_false(s.bank_relic(0))
	assert_false(s.melt_relic(0))
	assert_false(s.pick_melt(0, 0))
	assert_false(s.confirm_workbench())


func test_bad_relic_or_option_indices_change_nothing():
	var s := _session()
	_surface(s, [Treasure.of_dots(2, 5)] as Array[Treasure])
	assert_false(s.bank_relic(4))
	assert_false(s.melt_relic(-1))
	s.melt_relic(0)
	assert_false(s.pick_melt(0, 7))
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)


func test_melting_focuses_the_tray_and_banking_clears_it():
	var s := _session()
	_surface(s, [Treasure.of_dots(2, 5), Treasure.of_dots(3, 8)] as Array[Treasure])
	assert_eq(s.bench_focus, -1)
	s.melt_relic(1)
	assert_eq(s.bench_focus, 1)
	s.melt_relic(0)
	assert_eq(s.bench_focus, 0)
	s.bank_relic(1)
	assert_eq(s.bench_focus, 0, "banking another relic keeps the open tray")
	s.bank_relic(0)
	assert_eq(s.bench_focus, -1)


func test_bank_all_banks_only_the_undecided_relics():
	var s := _session()
	_surface(s, [Treasure.of_dots(2, 5), Treasure.of_dots(3, 8), Treasure.of_dots(1, 2)] as Array[Treasure])
	s.melt_relic(1)
	s.bank_undecided()
	assert_eq(s.bench().choice_of(0), SortingBench.Choice.BANK)
	assert_eq(s.bench().choice_of(1), SortingBench.Choice.MELT)
	assert_eq(s.bench().choice_of(2), SortingBench.Choice.BANK)


func test_a_blackout_loses_the_loot_to_a_ruin_stack_and_skips_the_workbench():
	var s := _session()
	s.run.state.level = StratumConfig.new(3, 99)
	_blackout(s, [Treasure.of_dots(3, 8), Treasure.of_dots(1, 2)] as Array[Treasure])
	assert_eq(s.screen, GameSession.SCREEN_INTERMISSION)
	assert_eq(s.last_dive.outcome, TurnResolver.OUTCOME_BLACKOUT)
	assert_eq([s.last_dive.points_banked, s.last_dive.points_lost, s.last_dive.relics_lost], [0, 10, 2])
	assert_false(s.has_bench())
	assert_true(s.continue_from_intermission())
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	var bottom := s.run.trench.tile_at(s.run.trench.length())
	assert_true(bottom.is_lost_loot)


func test_continue_is_refused_while_the_press_is_open():
	var s := _session()
	_surface(s, [Treasure.of_dots(1, 2)] as Array[Treasure])
	assert_false(s.continue_from_intermission())


func test_meeting_the_quota_ends_the_level_in_a_win():
	var s := _session()
	s.run.state.level = StratumConfig.new(4, 5)
	_surface(s, [Treasure.of_dots(3, 9)] as Array[Treasure])
	assert_true(BenchHelper.proceed(s))
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_true(s.won())


func test_running_out_of_dives_ends_the_level_in_a_loss():
	var s := _session()
	s.run.state.level = StratumConfig.new(1, 99)
	_blackout(s)
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_false(s.won())


func test_a_new_run_starts_the_next_seed_fresh():
	var s := _session()
	s.run.state.level = StratumConfig.new(1, 99)
	_blackout(s)
	s.new_run()
	assert_eq(s.seed_value, 4)
	assert_eq([s.screen, s.run.state.dive_number, s.run.state.archive_points], [GameSession.SCREEN_DIVING, 1, 0])


func test_the_screen_changes_are_announced():
	var s := _session()
	_surface(s, [Treasure.of_dots(1, 2)] as Array[Treasure])
	BenchHelper.proceed(s)
	assert_eq(_screens, [GameSession.SCREEN_WORKBENCH, GameSession.SCREEN_DIVING])


func test_gadget_offers_pass_through_to_the_hand():
	var s := _session()
	s.run.state.hand.offer([Tools.REVERSE_GEAR, Tools.SPARE_TANK] as Array[String], 1)
	assert_eq(s.pending_offer().size(), 2)
	assert_true(s.choose_offer([1] as Array[int]))
	assert_eq(s.run.state.hand.tools, [Tools.SPARE_TANK] as Array[String])


func test_a_melted_gadget_arrives_as_an_offer_on_the_next_dive():
	var s := _session()
	s.run.state.level = StratumConfig.new(3, 99)
	_surface(s, [Treasure.of_dots(1, 2)] as Array[Treasure])
	s.melt_relic(0)
	s.pick_melt(0, 0)
	s.confirm_workbench()
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_true(s.run.state.hand.has_pending_offer())
	assert_true(Tools.COMMON.has(s.pending_offer()[0]))


func test_winning_by_melting_nothing_and_banking_enough_goes_to_the_result():
	var s := _session()
	s.run.state.level = StratumConfig.new(1, 8)
	_surface(s, [Treasure.of_dots(3, 8)] as Array[Treasure])
	s.bank_relic(0)
	assert_true(s.confirm_workbench())
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_true(s.won())


func test_melting_the_only_relic_on_the_last_dive_lands_on_the_failed_result():
	var s := _session()
	s.run.state.level = StratumConfig.new(1, 8)
	_surface(s, [Treasure.of_dots(3, 8)] as Array[Treasure])
	s.melt_relic(0)
	s.pick_melt(0, 0)
	assert_true(s.confirm_workbench())
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	assert_false(s.won())


# --- tutorial level -------------------------------------------------------------------

func test_the_tutorial_level_starts_with_the_scripted_trench_and_three_card_belt():
	var s := GameSession.new(5)
	s.start_tutorial()
	assert_true(s.is_tutorial)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.resolver().conveyor.slot_names(), TutorialLevel.belt_cards())
	assert_eq([s.resolver().depth, s.resolver().o2, s.run.state.dive_number], [0, 24, 1])
	assert_eq(s.run.state.level.dives, LevelCatalog.lesson(1).dives)
	assert_eq(s.run.trench.length(), LevelCatalog.lesson(1).length())
	assert_eq(s.seed_value, TutorialLevel.SEED)


func test_a_restart_leaves_the_tutorial_and_gets_the_full_belt():
	var s := GameSession.new(5)
	s.start_tutorial()
	s.restart(5)
	assert_false(s.is_tutorial)
	assert_eq(s.resolver().conveyor.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))


func test_a_new_run_after_the_last_lesson_is_a_normal_level():
	var s := GameSession.new(5)
	s.start_tutorial(TutorialCampaign.LEVEL_COUNT)
	s.run.state.level = StratumConfig.new(3, 1)
	s.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	BenchHelper.proceed(s)
	s.new_run()
	assert_false(s.is_tutorial)
	assert_eq(s.resolver().conveyor.slots.size(), 5)


func test_the_collapse_plan_is_available_to_the_ui_after_a_dive():
	var s := GameSession.new(5)
	s.start_tutorial()
	s.resolver().extracted = true
	s.finish_dive_if_over()
	assert_not_null(s.run.last_collapse)


# --- level index: dive count and quota follow the level, not the seed ---------------------------

func _signature(graph: TrenchGraph) -> String:
	var parts: Array[String] = []
	for tile in graph.all_tiles():
		parts.append("%d:%d:%d" % [tile.highest_dots(), tile.treasures[0].points if tile.is_mystery() else 0, tile.current_dir])
	return ",".join(parts)


func test_new_runs_step_through_three_four_and_two_dives():
	var s := GameSession.new(5)
	var seen: Array = [[s.level_index, s.run.state.level.dives, s.run.state.level.quota]]
	for _i in 3:
		s.new_run()
		seen.append([s.level_index, s.run.state.level.dives, s.run.state.level.quota])
	assert_eq(seen, [[0, 3, 27], [1, 4, 44], [2, 2, 20], [3, 3, 32]])


func test_restarting_a_seed_goes_back_to_the_first_level():
	var s := GameSession.new(5)
	s.new_run()
	s.new_run()
	s.restart(9)
	assert_eq([s.level_index, s.run.state.level.dives, s.seed_value], [0, 3, 9])


func test_the_seed_only_picks_the_trench_contents_not_the_dive_count():
	var fresh := GameSession.new(6)
	var later := GameSession.new(5)
	later.new_run()
	assert_eq(later.seed_value, 6)
	assert_ne(later.run.state.level.dives, fresh.run.state.level.dives)
	assert_eq(_signature(TrenchGenerator.generate(6, 10)), _signature(fresh.run.trench), "the first level is the ten-tile cut of seed 6")


func test_free_levels_ramp_the_trench_depth_with_the_level_index():
	var s := GameSession.new(5)
	var depths: Array[int] = []
	for _i in 5:
		depths.append(s.run.trench.length())
		s.new_run()
	assert_eq(depths, [10, 14, 18, 18, 18] as Array[int])


func test_the_level_config_and_the_trench_agree_on_the_depth():
	var s := GameSession.new(5)
	for _i in 4:
		assert_eq(s.run.state.level.depth, s.run.trench.length())
		s.new_run()


func test_restarting_returns_to_the_ten_tile_level():
	var s := GameSession.new(5)
	s.new_run()
	s.new_run()
	s.restart(9)
	assert_eq(s.run.trench.length(), 10)


func test_the_same_seed_keeps_its_top_tiles_as_the_depth_grows():
	var first := GameSession.new(7)
	var top := _signature(TrenchGenerator.generate(7, 10))
	assert_eq(_signature(first.run.trench), top)
	var deeper := TrenchGenerator.generate(7, 18)
	var kept: Array[String] = []
	for placed in deeper.placements():
		if placed.depth <= 10:
			kept.append("%d:%d" % [placed.depth, placed.tile.highest_dots()])
	var base: Array[String] = []
	for placed in first.run.trench.placements():
		base.append("%d:%d" % [placed.depth, placed.tile.highest_dots()])
	assert_eq(kept, base)


func test_lessons_stay_scripted_and_off_the_ramp():
	var s := GameSession.new(5)
	for lesson in range(1, TutorialCampaign.LEVEL_COUNT + 1):
		s.start_tutorial(lesson)
		assert_eq(s.run.trench.all_tiles().size(), TutorialCampaign.trench(lesson).all_tiles().size())
		assert_eq(s.run.state.level.depth, ChunkAssembler.LENGTH, "a lesson level never reads the ramp")


func test_the_first_free_level_after_the_lessons_is_level_zero():
	var s := GameSession.new(5)
	s.start_tutorial(TutorialCampaign.LEVEL_COUNT)
	s.run.state.level = StratumConfig.new(3, 1)
	s.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	BenchHelper.proceed(s)
	s.new_run()
	assert_false(s.is_tutorial)
	assert_eq([s.level_index, s.run.state.level.dives], [0, 3])


func test_a_lost_free_level_still_moves_on_to_the_next_level():
	var s := GameSession.new(5)
	s.run.state.level = StratumConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	s.new_run()
	assert_eq(s.level_index, 1)


func test_lessons_have_no_free_level_index():
	var s := GameSession.new(5)
	s.new_run()
	s.start_tutorial(2)
	assert_eq(s.tutorial_level, 2)
	assert_eq(s.run.state.level.quota, TutorialCampaign.level(2).quota, "lessons keep their own scripted quota")


func test_skipping_the_lessons_also_starts_free_play_at_level_zero():
	var s := GameSession.new(5)
	s.new_run()
	s.new_run()
	s.start_tutorial(2)
	s.tutorial.skip()
	s.run.state.level = StratumConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	s.new_run()
	assert_eq([s.tutorial_level, s.level_index, s.run.state.level.dives], [0, 0, 3])


func test_a_session_can_start_any_free_level_directly():
	var s := GameSession.new(1)
	s.start_free_level(8, 1)
	assert_eq([s.level_index, s.seed_value, s.run.state.level.dives, s.run.state.level.quota, s.run.trench.length()], [1, 8, 4, 44, 14])
	s.start_free_level(8, 5)
	assert_eq([s.level_index, s.run.state.level.dives, s.run.trench.length()], [5, 2, 18])
