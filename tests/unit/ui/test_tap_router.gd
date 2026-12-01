extends GutTest

const PROPS := ConveyorState.ID_PROPELLERS


func _session() -> GameSession:
	return GameSession.new(3)


func _first_descent(session: GameSession, depth: int) -> void:
	session.planner.tap_card(5)
	var d: TurnPlanner.Destination = session.planner.destinations().filter(func(x): return x.depth == depth)[0]
	session.tap_destination(d)


func _centre(rect: Rect2) -> Vector2:
	return rect.position + rect.size / 2.0


func test_tapping_a_slot_selects_then_confirms():
	var s := _session()
	_first_descent(s, 1)
	var breather := s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(breather)), 0))
	assert_eq(s.planner.slot, breather)
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(breather)), 0)
	assert_true(report.legal)


func test_tapping_the_flush_tab_selects_the_flush_then_confirms_it():
	var s := _session()
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect()), 0))
	assert_true(s.planner.flushing)
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect()), 0)
	assert_true(report.legal)
	assert_eq(s.resolver().conveyor.batteries, 1)


func test_tapping_the_slot_four_tab_cycles_the_belt_without_a_battery():
	var s := _session()
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect(4)), 0))
	assert_true(s.planner.flushing)
	assert_eq(s.planner.slot, 4)
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect(4)), 0)
	assert_true(report.legal)
	assert_eq(s.resolver().conveyor.batteries, 0)
	assert_eq(s.resolver().conveyor.slots[0], ConveyorState.ID_SONAR)


func test_tapping_the_slot_three_tab_selects_a_cycle():
	var s := _session()
	TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect(3)), 0)
	assert_eq([s.planner.flushing, s.planner.slot], [true, 3])


func test_a_tab_tap_while_the_tutorial_locks_input_does_nothing():
	var s := _tutorial()
	TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect(3)), 0)
	assert_false(s.planner.has_selection())


func test_tapping_a_highlighted_row_previews_it_and_a_second_tap_moves_there():
	var s := _session()
	s.planner.tap_card(5)
	assert_null(TapRouter.trench_tap(s, 1))
	assert_eq(s.resolver().depth, 0, "the first tap is only a preview")
	assert_true(s.planner.is_confirmable())
	var report := TapRouter.trench_tap(s, 1)
	assert_true(report.legal)
	assert_eq(s.resolver().depth, 1)


func test_tapping_another_tile_moves_the_preview_instead_of_committing():
	var s := _session()
	s.planner.tap_card(5)
	TapRouter.trench_tap(s, 1)
	assert_null(TapRouter.trench_tap(s, 2))
	assert_eq(s.resolver().depth, 0)
	assert_eq(s.planner.focus.depth, 2)


func test_confirm_commits_a_previewed_tile():
	var s := _session()
	s.planner.tap_card(5)
	TapRouter.screen_tap(s, _centre(UiMetrics.tile_rect(1, 0)), 0)
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.confirm_rect()), 0)
	assert_true(report.legal)
	assert_eq(s.resolver().depth, 1)


func test_cancel_drops_the_selection_and_the_preview():
	var s := _session()
	s.planner.tap_card(5)
	TapRouter.trench_tap(s, 1)
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.cancel_rect()), 0))
	assert_false(s.planner.has_selection())
	assert_null(s.planner.focus)


func test_cancel_does_nothing_without_a_selection():
	var s := _session()
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.cancel_rect()), 0))
	assert_false(s.planner.has_selection())


func test_tapping_the_submarine_row_heads_home():
	var s := _session()
	_first_descent(s, 1)
	var slot := s.resolver().conveyor.slots.find(PROPS) + 1
	s.planner.tap_card(slot)
	TapRouter.trench_tap(s, 0)
	TapRouter.trench_tap(s, 0)
	assert_eq(s.screen, GameSession.SCREEN_INTERMISSION)


func test_tapping_empty_water_cancels_the_selection():
	var s := _session()
	s.planner.tap_card(5)
	assert_null(TapRouter.trench_tap(s, 40))
	assert_false(s.planner.has_selection())
	assert_eq(s.resolver().depth, 0)


func test_a_tile_gadget_takes_the_tapped_tile():
	var s := _session()
	s.run.state.hand.add(Gadgets.HYDRO_ANCHOR)
	s.planner.toggle_gadget(Gadgets.HYDRO_ANCHOR)
	TapRouter.trench_tap(s, 3)
	assert_eq(s.planner.gadget_tile, 3)


func test_screen_tap_routes_each_region():
	var s := _session()
	s.run.state.hand.add(Gadgets.REVERSE_GEAR)
	s.resolver().conveyor.batteries = 2
	TapRouter.screen_tap(s, _centre(UiMetrics.gadget_rect(0)), 0)
	assert_eq(s.planner.gadget_id, Gadgets.REVERSE_GEAR)
	TapRouter.screen_tap(s, _centre(UiMetrics.battery_button_rect(2)), 0)
	assert_eq(s.planner.batteries, 2)
	TapRouter.screen_tap(s, _centre(UiMetrics.battery_button_rect(2)), 0)
	assert_eq(s.planner.batteries, 0, "tapping the active spend turns it off")
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(2)), 0)
	assert_eq(s.planner.slot, 2)


func test_the_confirm_banner_commits_a_ready_play():
	var s := _session()
	_first_descent(s, 1)
	var breather := s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1
	s.planner.tap_card(breather)
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.confirm_rect()), 0)
	assert_not_null(report)
	assert_true(report.legal)


func test_the_mode_button_only_shows_for_salvage():
	var s := _session()
	assert_eq(TapRouter.mode_label(s), "")
	var salvage := s.resolver().conveyor.slots.find(ConveyorState.ID_SALVAGE) + 1
	s.planner.tap_card(salvage)
	assert_eq(TapRouter.mode_label(s), "PICK UP")
	TapRouter.screen_tap(s, _centre(UiMetrics.mode_button_rect()), 0)
	assert_true(s.planner.salvage_drop)
	assert_eq(TapRouter.mode_label(s), "DROP (tap loot)")
	s.planner.tap_flush()
	assert_eq(TapRouter.mode_label(s), "")


func test_tapping_a_backpack_bubble_names_that_treasure_for_the_gadget():
	var s := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(3, 8)]
	s.resolver().set_carried(loot)
	s.run.state.hand.add(Gadgets.BALLAST_BALLOON)
	s.planner.toggle_gadget(Gadgets.BALLAST_BALLOON)
	TapRouter.screen_tap(s, _centre(UiMetrics.loot_rect(1)), 0)
	assert_eq(s.planner.gadget_treasure, 1)


func test_a_stack_bubble_names_the_first_treasure_of_the_stack():
	var s := _session()
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(3, 8), Treasure.of_dots(2, 5)]
	loot[1].stacked = true
	loot[2].stacked = true
	s.resolver().set_carried(loot)
	s.run.state.hand.add(Gadgets.BALLAST_BALLOON)
	s.planner.toggle_gadget(Gadgets.BALLAST_BALLOON)
	TapRouter.screen_tap(s, _centre(UiMetrics.loot_rect(1)), 0)
	assert_eq(s.planner.gadget_treasure, 1)


func test_taps_outside_every_control_do_nothing():
	var s := _session()
	assert_null(TapRouter.screen_tap(s, Vector2(100, 20), 0))
	assert_false(s.planner.has_selection())


# --- workbench, intermission, result, offers -----------------------------------------

func _at_bench(loot: Array = [2, 4]) -> GameSession:
	var s := _session()
	s.run.state.level = LevelConfig.new(3, 99)
	var relics: Array[Treasure] = []
	for dots in loot:
		relics.append(Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x))
	s.resolver().set_carried(relics)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	return s


func test_tapping_bank_and_melt_assigns_a_relic():
	var s := _at_bench()
	assert_true(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_bank_rect(0, 2))))
	assert_eq(s.workbench().choice_of(0), Workbench.Choice.BANK)
	assert_true(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_melt_rect(1, 2))))
	assert_eq(s.workbench().choice_of(1), Workbench.Choice.MELT)
	assert_eq(s.bench_focus, 1)


func test_tapping_a_tray_option_picks_it_for_the_focused_relic():
	var s := _at_bench()
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_melt_rect(1, 2)))
	assert_true(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_tray_rect(2))))
	assert_not_null(s.workbench().picked(1))
	assert_eq(s.workbench().picked(1).key(), s.workbench().tray(1)[2].key())


func test_a_tray_tap_with_nothing_melted_does_nothing():
	var s := _at_bench()
	assert_false(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_tray_rect(0))))


func test_an_invisible_tray_takes_no_picks():
	var s := _at_bench()
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_melt_rect(0, 2)))
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_melt_rect(1, 2)))
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_bank_rect(1, 2)))
	assert_eq(s.bench_focus, -1, "banking the open relic closes the tray")
	assert_false(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_tray_rect(0))))
	assert_null(s.workbench().picked(0), "relic 0 is still melting but its tray is not on screen")


func test_tapping_a_melted_relics_row_reopens_its_tray():
	var s := _at_bench()
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_melt_rect(0, 2)))
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_melt_rect(1, 2)))
	assert_eq(s.bench_focus, 1)
	assert_true(TapRouter.workbench_tap(s, Vector2(UiMetrics.bench_row_rect(0, 2).position.x + 6, UiMetrics.bench_row_rect(0, 2).get_center().y)))
	assert_eq(s.bench_focus, 0)


func test_bank_all_assigns_everything_still_undecided():
	var s := _at_bench([1, 2, 3])
	assert_true(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_bank_all_rect())))
	assert_true(s.workbench().is_complete())


func test_confirm_waits_until_the_bench_is_complete():
	var s := _at_bench()
	assert_false(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_confirm_rect())))
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	TapRouter.workbench_tap(s, _centre(UiMetrics.bench_bank_all_rect()))
	assert_true(TapRouter.workbench_tap(s, _centre(UiMetrics.bench_confirm_rect())))
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.run.state.dive_number, 2)


func test_taps_in_empty_space_on_the_bench_do_nothing():
	var s := _at_bench()
	assert_false(TapRouter.workbench_tap(s, Vector2(2, 2)))


func test_after_a_blackout_the_continue_button_starts_the_next_dive():
	var s := _session()
	s.run.state.level = LevelConfig.new(3, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_false(TapRouter.intermission_tap(s, Vector2(2, 2)))
	assert_true(TapRouter.intermission_tap(s, _centre(UiMetrics.continue_rect())))
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


func test_the_result_button_starts_a_new_level():
	var s := _session()
	s.run.state.level = LevelConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	TapRouter.result_tap(s, _centre(UiMetrics.result_button_rect(1, 2)))
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.seed_value, 4)


func test_the_retry_button_replays_the_same_level_and_seed():
	var s := _session()
	s.run.state.level = LevelConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	TapRouter.result_tap(s, _centre(UiMetrics.result_button_rect(0, 2)))
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.seed_value, 3)


func test_a_won_level_has_one_button_in_the_old_place():
	var s := _session()
	s.run.state.level = LevelConfig.new(1, 5)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 9)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_undecided()
	s.confirm_workbench()
	TapRouter.result_tap(s, _centre(UiMetrics.result_button_rect()))
	assert_eq(s.seed_value, 4)


func test_offer_taps_toggle_options_and_finish():
	var s := _session()
	s.run.state.hand.add(Gadgets.REVERSE_GEAR)
	s.run.state.hand.offer([Gadgets.SPARE_O2_CANISTER, Gadgets.EMERGENCY_OVERCLOCK] as Array[String], 1)
	var model := OfferModel.new(s)
	assert_false(TapRouter.offer_tap(model, _centre(UiMetrics.offer_option_rect(1))))
	assert_eq(model.kept, [1] as Array[int])
	assert_false(TapRouter.offer_tap(model, _centre(UiMetrics.offer_hand_rect(0))))
	assert_eq(model.discarded, [0] as Array[int])
	assert_true(TapRouter.offer_tap(model, _centre(UiMetrics.offer_done_rect())))
	assert_eq(s.run.state.hand.gadgets, [Gadgets.EMERGENCY_OVERCLOCK] as Array[String])


# --- tutorial gating ----------------------------------------------------------------

const TUTORIAL_PATH := "user://test_router_progress.cfg"


func after_all() -> void:
	DirAccess.remove_absolute(TUTORIAL_PATH)


func _tutorial() -> GameSession:
	DirAccess.remove_absolute(TUTORIAL_PATH)
	var s := GameSession.new(1, TutorialProgress.new(TUTORIAL_PATH))
	s.start_tutorial()
	return s


func test_the_first_tutorial_step_ignores_every_tap_except_propellers_then_the_target_tile():
	var s := _tutorial()
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(1)), 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(2)), 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect()), 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.battery_button_rect(1)), 0)
	assert_false(s.planner.has_selection(), "nothing but slot 3 can be selected")
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(3)), 0)
	assert_eq(s.planner.slot, 3)
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.tile_rect(2, 0)), 0))
	assert_true(s.planner.has_selection(), "a wrong tile neither moves nor cancels")
	assert_eq(s.resolver().depth, 0)
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.tile_rect(3, 0)), 0))
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.tile_rect(3, 0)), 0)
	assert_true(report.legal)
	assert_eq(s.resolver().depth, 3)


func test_tapping_the_prompt_dismisses_it_and_unlocks_the_screen():
	var s := _tutorial()
	assert_null(TapRouter.screen_tap(s, _centre(UiMetrics.PROMPT), 0))
	assert_null(s.tutorial.prompt())
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(1)), 0)
	assert_eq(s.planner.slot, 1)


func test_tapping_skip_ends_the_tutorial():
	var s := _tutorial()
	TapRouter.screen_tap(s, _centre(UiMetrics.PROMPT_SKIP), 0)
	assert_false(s.tutorial.is_active())
	assert_true(s.tutorial.permits_slot(1))


func test_the_pickup_step_takes_salvage_taps_and_nothing_else():
	var s := _tutorial()
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(3)), 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.tile_rect(3, 0)), 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.tile_rect(3, 0)), 0)
	s.tutorial.dismiss()
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(2)), 0)
	assert_eq(s.planner.slot, 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(3)), 0)
	var report := TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(3)), 0)
	assert_true(report.legal)
	assert_eq(s.resolver().carried.size(), 1)


func test_slots_beyond_a_short_belt_do_nothing():
	var s := _tutorial()
	s.tutorial.skip()
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(4)), 0)
	TapRouter.screen_tap(s, _centre(UiMetrics.slot_rect(5)), 0)
	assert_false(s.planner.has_selection())
	TapRouter.screen_tap(s, _centre(UiMetrics.flush_tab_rect()), 0)
	assert_false(s.planner.has_selection(), "a three-card belt has no Slot 5 to flush")


# --- fork columns ------------------------------------------------------------------------

func test_tapping_the_left_or_right_tile_of_a_fork_row_takes_that_lane():
	var s := _tutorial_at(3)
	s.tutorial.skip()
	s.planner.tap_card(5)
	var right := UiMetrics.tile_rect(2, 0, TrenchLayout.RIGHT).get_center()
	assert_null(TapRouter.screen_tap(s, right, 0))
	assert_eq(s.run.trench.forks()[0].chosen, 0, "previewing does not switch lanes")
	var report := TapRouter.screen_tap(s, right, 0)
	assert_true(report.legal, report.reason)
	assert_eq(s.run.trench.forks()[0].chosen, 1)
	assert_eq(s.resolver().depth, 2)

	var other := _tutorial_at(3)
	other.tutorial.skip()
	other.planner.tap_card(5)
	TapRouter.screen_tap(other, UiMetrics.tile_rect(2, 0, TrenchLayout.LEFT).get_center(), 0)
	TapRouter.screen_tap(other, UiMetrics.tile_rect(2, 0, TrenchLayout.LEFT).get_center(), 0)
	assert_eq(other.run.trench.forks()[0].chosen, 0)
	assert_eq(other.resolver().depth, 2)


func test_a_single_lane_row_ignores_which_side_was_tapped():
	var s := _session()
	s.planner.tap_card(5)
	TapRouter.trench_tap(s, 1, TrenchLayout.RIGHT)
	var report := TapRouter.trench_tap(s, 1, TrenchLayout.LEFT)
	assert_true(report.legal, "either side previews and then commits the same tile")


func _tutorial_at(level_number: int) -> GameSession:
	DirAccess.remove_absolute(TUTORIAL_PATH)
	var s := GameSession.new(1, TutorialProgress.new(TUTORIAL_PATH))
	s.start_tutorial(level_number)
	return s


# --- keyboard shortcuts (1-5 pick a belt slot, Space confirms) -------------------------

func _no_brief() -> GameSession:
	var s := _session()
	s.brief.enabled = false
	s.brief.dismiss()
	return s


func test_a_number_key_taps_that_conveyor_slot():
	var s := _no_brief()
	assert_null(TapRouter.key_press(s, KEY_5))
	assert_eq(s.planner.slot, 5)


func test_the_keypad_numbers_work_too():
	var s := _no_brief()
	TapRouter.key_press(s, KEY_KP_5)
	assert_eq(s.planner.slot, 5)


func test_space_confirms_a_previewed_card():
	var s := _no_brief()
	_first_descent(s, 1)
	var breather := s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1
	TapRouter.key_press(s, KEY_0 + breather)
	assert_true(s.planner.is_confirmable())
	var report := TapRouter.key_press(s, KEY_SPACE)
	assert_not_null(report)
	assert_true(report.legal)


func test_space_with_nothing_to_confirm_does_nothing():
	var s := _no_brief()
	assert_null(TapRouter.key_press(s, KEY_SPACE))
	assert_false(s.planner.has_selection())


func test_other_keys_are_ignored():
	var s := _no_brief()
	assert_null(TapRouter.key_press(s, KEY_A))
	assert_null(TapRouter.key_press(s, KEY_6))
	assert_false(s.planner.has_selection())


func test_keys_do_nothing_off_the_diving_screen_or_under_the_brief():
	var s := _session()
	s.brief.enabled = true
	s.start_free_level(7, 0)
	assert_true(s.brief.visible)
	TapRouter.key_press(s, KEY_5)
	assert_false(s.planner.has_selection())
	s.brief.enabled = false
	s.brief.dismiss()
	s.screen = GameSession.SCREEN_INTERMISSION
	TapRouter.key_press(s, KEY_5)
	assert_false(s.planner.has_selection())


func test_a_number_key_follows_the_tutorial_lock():
	var s := _tutorial()
	var locked := 0
	for slot in range(1, 6):
		if not s.tutorial.permits_slot(slot):
			locked += 1
			TapRouter.key_press(s, KEY_0 + slot)
			assert_false(s.planner.has_selection(), "slot %d is locked" % slot)
	assert_gt(locked, 0)
