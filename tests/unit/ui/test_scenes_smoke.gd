extends GutTest

## The scenes are thin, but they still have to load, draw and take input
## without errors. These drive the real nodes with real input events.

const Factory := preload("res://tests/support/trench_factory.gd")
const SMOKE_PROGRESS_PATH := "user://test_smoke_progress.cfg"


func after_all() -> void:
	DirAccess.remove_absolute(SMOKE_PROGRESS_PATH)


## The game always runs inside the stage shell's 270x480 SubViewport.
func _host(main: Control) -> void:
	var host := SubViewport.new()
	host.size = UiMetrics.SIZE
	add_child_autofree(host)
	host.add_child(main)


func _main(options: LaunchOptions = null) -> Control:
	DirAccess.remove_absolute(SMOKE_PROGRESS_PATH)
	var main: Control = load("res://src/ui/Main.tscn").instantiate()
	main.progress_path = SMOKE_PROGRESS_PATH
	main.launch_options = options if options != null else LaunchOptions.from_args(PackedStringArray(["--no-tutorial"]))
	_host(main)
	await wait_process_frames(2)
	if options == null:
		main.session.brief.enabled = false
		main.session.brief.dismiss()
		main.session.restart(5)
		await wait_process_frames(2)
	return main


func _click(screen: Control, pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = pos
	screen._gui_input(event)


func _centre(rect: Rect2) -> Vector2:
	return rect.position + rect.size / 2.0


func test_the_main_scene_loads_and_shows_the_diving_screen():
	var main := await _main()
	assert_true(main.game.visible)
	assert_false(main.intermission.visible)
	assert_false(main.result.visible)
	await wait_process_frames(3)
	assert_eq(main.session.screen, GameSession.SCREEN_DIVING)


func test_a_real_tap_sequence_takes_the_first_dive_step():
	var main := await _main()
	_click(main.game, _centre(UiMetrics.slot_rect(5)))
	await wait_process_frames(2)
	assert_eq(main.session.planner.slot, 5)
	_click(main.game, _centre(UiMetrics.tile_rect(2, 0)))
	await wait_process_frames(1)
	_click(main.game, _centre(UiMetrics.tile_rect(2, 0)))
	await wait_process_frames(3)
	assert_true(main.session.resolver().depth > 0, "the diver left the submarine")
	assert_false(main.session.planner.has_selection())


func test_the_trench_scrolls_with_the_diver_and_keeps_drawing():
	var main := await _main()
	main.session.resolver().depth = 12
	main.game.diver_row = 12.0
	await wait_process_frames(3)
	assert_eq(main.session.screen, GameSession.SCREEN_DIVING)


func test_every_screen_draws_without_errors():
	var main := await _main()
	main.session.run.state.level = LevelConfig.new(3, 99)
	main.session.resolver().set_carried([Treasure.of_dots(3, 9), Treasure.of_dots(4, 13)] as Array[Treasure])
	main.session.resolver().extracted = true
	main.session.finish_dive_if_over()
	await wait_process_frames(3)
	assert_true(main.workbench.visible, "a surfaced backpack opens the press")
	main.session.melt_relic(0)
	main.session.bank_relic(1)
	await wait_process_frames(2)
	_click(main.workbench, _centre(UiMetrics.bench_tray_rect(1)))
	await wait_process_frames(2)
	_click(main.workbench, _centre(UiMetrics.bench_confirm_rect()))
	await wait_process_frames(2)
	assert_true(main.game.visible)
	main.session.resolver().blacked_out = true
	main.session.finish_dive_if_over()
	await wait_process_frames(3)
	assert_true(main.intermission.visible, "a blackout intermission draws with CONTINUE")
	_click(main.intermission, _centre(UiMetrics.continue_rect()))
	await wait_process_frames(2)
	assert_true(main.game.visible)
	main.session.resolver().blacked_out = true
	main.session.finish_dive_if_over()
	await wait_process_frames(3)
	assert_true(main.result.visible)
	_click(main.result, _centre(UiMetrics.result_button_rect()))
	await wait_process_frames(2)
	assert_true(main.game.visible)
	assert_eq(main.session.run.state.dive_number, 1)


func test_the_gadget_offer_dialog_appears_and_resolves_through_the_scene():
	var main := await _main()
	main.session.run.state.hand.offer([Gadgets.REVERSE_GEAR, Gadgets.SPARE_O2_CANISTER] as Array[String], 1)
	await wait_process_frames(3)
	assert_true(main.offers.visible)
	_click(main.offers, _centre(UiMetrics.offer_option_rect(0)))
	_click(main.offers, _centre(UiMetrics.offer_done_rect()))
	await wait_process_frames(2)
	assert_false(main.offers.visible)
	assert_eq(main.session.run.state.hand.gadgets, [Gadgets.REVERSE_GEAR] as Array[String])


func test_previews_highlights_gadgets_and_low_oxygen_all_render():
	var main := await _main()
	var s: GameSession = main.session
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 1)[0])
	await wait_process_frames(3)
	s.run.state.hand.add(Gadgets.SPARE_O2_CANISTER)
	s.resolver().o2 = 4 # critical: vignette and heartbeat
	s.resolver().conveyor.batteries = 3
	s.planner.toggle_gadget(Gadgets.SPARE_O2_CANISTER)
	s.planner.tap_card(2)
	s.planner.set_batteries(2)
	await wait_process_frames(3)
	s.planner.tap_flush()
	await wait_process_frames(2)
	s.planner.tap_card(5)
	await wait_process_frames(2)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


func test_a_scene_turn_triggers_feedback_without_errors():
	var main := await _main()
	var s: GameSession = main.session
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 2)[0])
	await wait_process_frames(4)
	s.resolver().o2 = 8
	s.tap_flush()
	s.tap_flush()
	await wait_process_frames(3)
	assert_true(s.resolver().conveyor.batteries >= 1)


func test_the_demo_driver_plays_a_run_to_the_result_screen_one_tick_at_a_time():
	var main := await _main()
	main.session.restart(7)
	var driver := DemoDriver.new()
	add_child_autofree(driver)
	driver.setup(main.session, "")
	var ticks := 0
	while main.session.screen != GameSession.SCREEN_RESULT and ticks < 400:
		driver.tick()
		ticks += 1
		await wait_process_frames(1)
	assert_eq(main.session.screen, GameSession.SCREEN_RESULT)
	driver.tick() # one more tick: the bot reports it is done
	assert_true(driver.finished)


func test_every_screen_fills_the_canvas_so_the_gui_can_hit_it():
	var main := await _main()
	for screen in [main.game, main.intermission, main.workbench, main.result, main.offers, main.brief]:
		assert_eq(screen.size, Vector2(UiMetrics.SIZE), "%s covers the portrait canvas" % screen.get_class())


## The control Godot's GUI would hand a click at `pos` to: the topmost visible
## child that stops the mouse and contains the point.
func _topmost_at(main: Control, pos: Vector2) -> Control:
	var children := main.get_children()
	children.reverse()
	for child in children:
		if child is Control and child.visible and child.mouse_filter == Control.MOUSE_FILTER_STOP and child.get_global_rect().has_point(pos):
			return child
	return null


func test_every_tap_target_on_the_diving_screen_reaches_the_diving_screen():
	var main := await _main()
	var targets: Array[Vector2] = [_centre(UiMetrics.slot_rect(1)), _centre(UiMetrics.slot_rect(5)),
		_centre(UiMetrics.flush_tab_rect()), _centre(UiMetrics.tile_rect(2, 0)),
		_centre(UiMetrics.gadget_rect(0)), _centre(UiMetrics.battery_button_rect(2)), _centre(UiMetrics.confirm_rect()),
		_centre(UiMetrics.loot_rect(0))]
	for pos in targets:
		assert_eq(_topmost_at(main, pos), main.game, "a click at %s lands on the diving screen" % pos)


func test_the_intermission_result_and_offer_screens_take_the_clicks_when_they_are_showing():
	var main := await _main()
	main.session.run.state.hand.offer([Gadgets.REVERSE_GEAR] as Array[String], 1)
	await wait_process_frames(2)
	assert_eq(_topmost_at(main, _centre(UiMetrics.offer_done_rect())), main.offers)
	main.session.choose_offer([0] as Array[int])
	main.session.resolver().set_carried([Treasure.of_dots(1, 2)] as Array[Treasure])
	main.session.resolver().extracted = true
	main.session.finish_dive_if_over()
	await wait_process_frames(2)
	assert_eq(_topmost_at(main, _centre(UiMetrics.bench_bank_rect(0, 1))), main.workbench)
	main.session.bank_relic(0)
	main.session.confirm_workbench()
	main.session.resolver().blacked_out = true
	main.session.finish_dive_if_over()
	await wait_process_frames(2)
	assert_eq(_topmost_at(main, _centre(UiMetrics.continue_rect())), main.intermission)


# --- tutorial overlay ---------------------------------------------------------------

func _tutorial_main() -> Control:
	var main := await _main()
	main.session.start_tutorial()
	await wait_process_frames(3)
	return main


func test_the_tutorial_overlay_draws_and_takes_real_taps_through_every_step():
	var main := await _tutorial_main()
	var s: GameSession = main.session
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.BELT)
	_click(main.game, _centre(UiMetrics.slot_rect(1)))
	assert_false(s.planner.has_selection(), "the spotlight blocks the other cards")
	_click(main.game, _centre(UiMetrics.slot_rect(3)))
	await wait_process_frames(2)
	_click(main.game, _centre(UiMetrics.tile_rect(3, 0)))
	await wait_process_frames(1)
	_click(main.game, _centre(UiMetrics.tile_rect(3, 0)))
	await wait_process_frames(3)
	assert_eq(s.resolver().depth, 3)
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.SLIDE)
	_click(main.game, _centre(UiMetrics.PROMPT))
	await wait_process_frames(2)
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.PICKUP)
	_click(main.game, _centre(UiMetrics.slot_rect(3)))
	_click(main.game, _centre(UiMetrics.slot_rect(3)))
	await wait_process_frames(3)
	assert_eq(s.resolver().carried.size(), 1)
	s.resolver().o2 = 14
	s.planner.tap_card(s.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 2)[0])
	await wait_process_frames(3)
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.LOW_AIR)


func test_the_collapse_animation_runs_on_dive_two_and_finishes():
	var main := await _tutorial_main()
	var s: GameSession = main.session
	s.resolver().set_carried([Treasure.of_dots(1, 3)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.melt_relic(0)
	s.pick_melt(0, 0)
	s.confirm_workbench()
	await wait_process_frames(3)
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.COLLAPSE)
	assert_not_null(main.game._collapse_plan, "the screen picked the animation up")
	assert_gt(main.game._collapse_frames().size(), 0)
	var paused_at: float = main.game._collapse_time
	await wait_process_frames(4)
	assert_eq(main.game._collapse_time, paused_at, "the animation waits behind the gadget offer")
	main.session.choose_offer([0] as Array[int])
	main.game._collapse_time = CollapseAnimation.DURATION
	await wait_process_frames(3)
	assert_eq(main.game._collapse_frames().size(), 0, "then the live trench shows")
	_click(main.game, _centre(UiMetrics.PROMPT_SKIP))
	await wait_process_frames(2)
	assert_false(s.tutorial.is_active())


func test_the_three_card_belt_draws_without_errors():
	var main := await _tutorial_main()
	main.session.tutorial.skip()
	main.session.planner.tap_card(3)
	await wait_process_frames(3)
	assert_eq(main.session.screen, GameSession.SCREEN_DIVING)


func test_the_tutorial_overlay_sits_above_the_game_screen_and_does_not_steal_clicks():
	var main := await _tutorial_main()
	assert_eq(_topmost_at(main, _centre(UiMetrics.PROMPT)), main.game)


func _assert_lesson_one_dive_one(main: Control) -> void:
	var s: GameSession = main.session
	assert_true(s.is_tutorial)
	assert_eq(s.tutorial_level, 1)
	assert_eq(s.run.state.level.quota, TutorialLevel.QUOTA)
	assert_eq(s.run.state.level.dives, TutorialLevel.DIVES)
	assert_eq(s.resolver().conveyor.slot_names(), ConveyorState.TUTORIAL_ORDER)
	assert_eq(s.run.trench.length(), TutorialLevel.LAYOUT.size())
	for tile in s.run.trench.all_tiles():
		assert_false(tile.has_coral, "lesson 1 has no coral")
		assert_false(tile.has_current(), "lesson 1 has no currents")
		assert_false(tile.has_vent, "lesson 1 has no vents")
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.BELT)
	var hud := HudModel.from(s)
	assert_false(hud.show_batteries)
	assert_false(hud.show_gadgets)


func test_main_with_tutorial_flag_starts_lesson_one_even_when_saved_completed():
	TutorialProgress.new(SMOKE_PROGRESS_PATH).mark_completed()
	var main: Control = load("res://src/ui/Main.tscn").instantiate()
	main.progress_path = SMOKE_PROGRESS_PATH
	main.launch_options = LaunchOptions.from_args(PackedStringArray(["--tutorial"]))
	add_child_autofree(main)
	await wait_process_frames(3)
	_assert_lesson_one_dive_one(main)


func test_main_with_tutorial_flag_before_double_dash_starts_lesson_one():
	TutorialProgress.new(SMOKE_PROGRESS_PATH).mark_completed()
	var main: Control = load("res://src/ui/Main.tscn").instantiate()
	main.progress_path = SMOKE_PROGRESS_PATH
	main.launch_options = LaunchOptions.from_args(PackedStringArray(), PackedStringArray(["res://src/ui/Main.tscn", "--tutorial"]))
	add_child_autofree(main)
	await wait_process_frames(3)
	_assert_lesson_one_dive_one(main)


func test_main_first_launch_without_flags_starts_lesson_one():
	var main := await _main(LaunchOptions.from_args(PackedStringArray()))
	await wait_process_frames(2)
	_assert_lesson_one_dive_one(main)


# --- teaching levels 2-4 ---------------------------------------------------------------

func _lesson_main(level_number: int) -> Control:
	var main := await _main()
	main.session.start_tutorial(level_number)
	await wait_process_frames(3)
	return main


func test_lesson_two_takes_real_taps_on_sonar_and_reveals_the_tile():
	var main := await _lesson_main(2)
	var s: GameSession = main.session
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.SONAR)
	_click(main.game, _centre(UiMetrics.slot_rect(3)))
	assert_false(s.planner.has_selection(), "only Sonar is allowed")
	_click(main.game, _centre(UiMetrics.slot_rect(4)))
	_click(main.game, _centre(UiMetrics.slot_rect(4)))
	await wait_process_frames(3)
	assert_true(s.run.trench.tile_at(TutorialCampaign.SONAR_TARGET_DEPTH).revealed)
	assert_null(s.tutorial.prompt())


func test_the_sonar_card_clicks_onto_the_belt_with_a_slide_in():
	var main := await _lesson_main(2)
	await wait_process_frames(2)
	assert_gt(main.game._offsets[3], 0.0, "the new card starts to the right of its slot")
	await get_tree().create_timer(0.7).timeout
	assert_eq(main.game._offsets[3], 0.0)


func test_lesson_three_draws_both_lanes_and_a_real_tap_takes_the_right_one():
	var main := await _lesson_main(3)
	var s: GameSession = main.session
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.FORK)
	_click(main.game, _centre(UiMetrics.PROMPT))
	_click(main.game, _centre(UiMetrics.slot_rect(5)))
	await wait_process_frames(2)
	_click(main.game, _centre(UiMetrics.tile_rect(2, 0, TrenchLayout.RIGHT)))
	await wait_process_frames(1)
	_click(main.game, _centre(UiMetrics.tile_rect(2, 0, TrenchLayout.RIGHT)))
	await get_tree().create_timer(0.8).timeout
	assert_eq(s.run.trench.forks()[0].chosen, 1)
	assert_eq(s.resolver().depth, 2)
	assert_eq(main.game.diver_row, float(s.run.trench.row_of(2)))


func test_the_diver_row_includes_the_gap_below_a_shorter_lane():
	var main := await _lesson_main(3)
	var s: GameSession = main.session
	s.tutorial.skip()
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 3 and d.column == TrenchLayout.CENTRE)[0])
	await get_tree().create_timer(1.0).timeout
	assert_eq(main.game.diver_row, 4.0, "depth 3 on the short route is drawn on row 4")


func test_lesson_four_shows_the_coral_tooltip_for_propellers_and_then_the_current_one():
	var main := await _lesson_main(4)
	var s: GameSession = main.session
	s.resolver().conveyor.slots = [ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR, ConveyorState.ID_TOW, ConveyorState.ID_PROPELLERS] as Array[String]
	s.planner.tap_card(5)
	await wait_process_frames(3)
	assert_eq(HazardTooltips.for_session(s, null).kind, HazardTooltips.Kind.CORAL)
	s.planner.clear()
	s.run.trench.tile_at(3).smash()
	s.resolver().depth = 4
	s.planner.tap_card(5)
	await wait_process_frames(3)
	assert_eq(HazardTooltips.for_session(s, null).kind, HazardTooltips.Kind.CURRENT)
	main.game._hover = s.planner.destinations().filter(func(d): return d.depth == TutorialCampaign.CURRENT_DEPTH)[0]
	await wait_process_frames(2)
	assert_eq(HazardTooltips.for_session(s, main.game._hover).kind, HazardTooltips.Kind.CURRENT)


func test_the_gadget_lesson_dims_the_screen_around_the_tray_and_draws():
	var main := await _lesson_main(4)
	var s: GameSession = main.session
	s.run.state.hand.offer([Gadgets.SPARE_O2_CANISTER] as Array[String], 1)
	await wait_process_frames(2)
	s.choose_offer([0] as Array[int])
	await wait_process_frames(3)
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.GADGET)
	assert_true(s.tutorial.prompt().tray)


func test_the_result_screen_names_the_lesson_and_its_button():
	var main := await _lesson_main(2)
	var s: GameSession = main.session
	s.run.state.level = LevelConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	await wait_process_frames(3)
	assert_true(main.result.visible)
	assert_eq(s.result_label(), "RETRY LESSON >>")
	_click(main.result, _centre(UiMetrics.result_button_rect()))
	await wait_process_frames(3)
	assert_true(main.game.visible)
	assert_eq(s.tutorial_level, 2)


func test_a_fork_lesson_draws_the_second_dive_after_the_lane_collapse():
	var main := await _lesson_main(3)
	var s: GameSession = main.session
	s.tutorial.skip()
	s.resolver().extracted = true
	s.finish_dive_if_over()
	BenchHelper.proceed(s)
	s.choose_offer([0] as Array[int])
	await wait_process_frames(3)
	assert_eq(s.run.trench.forks().size(), 0, "the sand-only lane vanished and the fork unwrapped")
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


# --- playtest polish ---------------------------------------------------------------------

func test_a_normal_dive_after_the_first_opens_with_the_collapse_animation():
	var main := await _main()
	var s: GameSession = main.session
	s.run.state.level = LevelConfig.new(3, 99)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	BenchHelper.proceed(s)
	await wait_process_frames(3)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_not_null(main.game._collapse_plan, "every dive after the first settles the trench in view")
	main.game._collapse_time = CollapseAnimation.DURATION
	s.choose_offer([0] as Array[int])
	await wait_process_frames(3)
	assert_eq(main.game._collapse_frames().size(), 0)


func test_the_first_dive_of_a_level_has_no_collapse_to_show():
	var main := await _main()
	assert_null(main.game._collapse_plan)


func test_preview_then_confirm_with_real_clicks():
	var main := await _main()
	var s: GameSession = main.session
	_click(main.game, _centre(UiMetrics.slot_rect(5)))
	await wait_process_frames(2)
	_click(main.game, _centre(UiMetrics.tile_rect(1, 0)))
	await wait_process_frames(2)
	assert_eq(s.resolver().depth, 0, "the first tap only previews")
	assert_not_null(s.planner.focus)
	_click(main.game, _centre(UiMetrics.confirm_rect()))
	await wait_process_frames(3)
	assert_eq(s.resolver().depth, 1)
	assert_null(s.planner.focus)


func test_the_cancel_button_clears_the_selection_with_a_real_click():
	var main := await _main()
	var s: GameSession = main.session
	_click(main.game, _centre(UiMetrics.slot_rect(5)))
	await wait_process_frames(2)
	assert_true(s.planner.has_selection())
	_click(main.game, _centre(UiMetrics.cancel_rect()))
	await wait_process_frames(2)
	assert_false(s.planner.has_selection())


func test_a_committed_turn_floats_its_air_cost_over_the_gauge():
	var main := await _main()
	var s: GameSession = main.session
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations()[0])
	await wait_process_frames(2)
	assert_gt(main.game._floaters.size(), 0)
	assert_eq(main.game._floaters[0].text, "O2 -1")
	await get_tree().create_timer(1.3).timeout
	assert_eq(main.game._floaters.size(), 0, "they fade away on their own")


func test_breathing_floats_the_gain_and_the_drain_one_above_the_other():
	var main := await _main()
	var s: GameSession = main.session
	s.resolver().o2 = 10
	var breather := s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1
	s.tap_card(breather)
	s.tap_card(breather)
	await wait_process_frames(2)
	var texts: Array = main.game._floaters.map(func(f: Dictionary) -> String: return f.text)
	assert_eq(texts, ["O2 +2", "O2 -1"])
	assert_ne(main.game._floaters[0].pos.y, main.game._floaters[1].pos.y, "they do not overprint")


func test_the_air_warning_draws_in_every_state():
	var main := await _main()
	var s: GameSession = main.session
	s.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	s.resolver().o2 = 11
	await wait_process_frames(3)
	assert_eq(HudModel.from(s).warning, TurnaroundWarning.LOW_AIR)
	s.resolver().o2 = 2
	await wait_process_frames(3)
	assert_eq(HudModel.from(s).warning, TurnaroundWarning.BLACKOUT_RISK)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


func test_the_workbench_answers_to_the_rectangles_it_is_drawn_in():
	var main := await _main()
	var s: GameSession = main.session
	s.run.state.level = LevelConfig.new(3, 99)
	s.resolver().set_carried([Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	await wait_process_frames(30)
	_click(main.workbench, _centre(UiMetrics.bench_bank_rect(0, 2)))
	await wait_process_frames(2)
	_click(main.workbench, _centre(UiMetrics.bench_melt_rect(1, 2)))
	await wait_process_frames(2)
	_click(main.workbench, _centre(UiMetrics.bench_tray_rect(2)))
	await wait_process_frames(2)
	_click(main.workbench, _centre(UiMetrics.bench_confirm_rect()))
	await wait_process_frames(3)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.run.state.research_points, 5)


func test_the_end_screens_draw_and_their_buttons_take_real_clicks():
	var main := await _main()
	var s: GameSession = main.session
	var seed_before := s.seed_value
	s.run.state.level = LevelConfig.new(1, 99)
	s.resolver().set_carried([Treasure.of_dots(3, 8)] as Array[Treasure])
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	await wait_process_frames(30)
	assert_true(main.result.visible)
	_click(main.result, _centre(UiMetrics.result_button_rect(0, 2)))
	await wait_process_frames(3)
	assert_true(main.game.visible, "RETRY LEVEL starts the same level again")
	assert_eq(s.seed_value, seed_before)


# --- soft-cycle flush ------------------------------------------------------------------------

func test_real_clicks_on_the_slot_four_tab_cycle_the_belt_without_a_battery():
	var main := await _main()
	var s: GameSession = main.session
	_click(main.game, _centre(UiMetrics.flush_tab_rect(4)))
	await wait_process_frames(2)
	assert_true(s.planner.flushing)
	assert_eq(s.planner.slot, 4)
	_click(main.game, _centre(UiMetrics.confirm_rect()))
	await wait_process_frames(3)
	assert_eq(s.resolver().conveyor.batteries, 0)
	assert_eq(s.resolver().conveyor.slots[0], ConveyorState.ID_SONAR)


func test_the_slot_five_tab_still_earns_the_battery_with_a_real_click():
	var main := await _main()
	var s: GameSession = main.session
	_click(main.game, _centre(UiMetrics.flush_tab_rect(5)))
	_click(main.game, _centre(UiMetrics.flush_tab_rect(5)))
	await wait_process_frames(3)
	assert_eq(s.resolver().conveyor.batteries, 1)


func test_every_flush_state_draws_without_errors():
	var main := await _main()
	var s: GameSession = main.session
	for slot in [3, 4, 5]:
		s.planner.tap_flush(slot)
		await wait_process_frames(2)
	s.resolver().conveyor.batteries = 3
	await wait_process_frames(2)
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


# --- the level brief ----------------------------------------------------------------------

func _main_with_brief() -> Control:
	var main: Control = load("res://src/ui/Main.tscn").instantiate()
	_host(main)
	await wait_process_frames(2)
	main.session.restart(5)
	await wait_process_frames(2)
	return main


func test_a_new_level_opens_the_brief_over_the_diving_screen_and_it_takes_the_taps():
	var main := await _main_with_brief()
	assert_true(main.session.brief.visible)
	assert_true(main.brief.visible)
	assert_eq(_topmost_at(main, _centre(UiMetrics.slot_rect(3))), main.brief, "the slip is on top of the dive controls")


func test_a_tap_on_the_brief_slides_it_away_and_the_dive_is_playable():
	var main := await _main_with_brief()
	_click(main.brief, Vector2(135, 240))
	await get_tree().create_timer(LevelBrief.SLIDE_TIME + 0.3).timeout
	assert_false(main.brief.visible)
	assert_eq(_topmost_at(main, _centre(UiMetrics.slot_rect(3))), main.game)


func test_the_brief_leaves_by_itself_after_about_a_second():
	var main := await _main_with_brief()
	await get_tree().create_timer(LevelBrief.READ_TIME + LevelBrief.SLIDE_TIME + 0.4).timeout
	assert_false(main.session.brief.visible)
	assert_false(main.brief.visible)


func test_the_gauge_slams_when_the_press_banks_and_the_result_stamps_a_win():
	var main := await _main()
	var s: GameSession = main.session
	s.run.state.level = LevelConfig.new(1, 5)
	s.resolver().set_carried([Treasure.of_dots(3, 8)] as Array[Treasure])
	s.resolver().extracted = true
	s.finish_dive_if_over()
	await wait_process_frames(3)
	s.bank_relic(0)
	s.confirm_workbench()
	await wait_process_frames(3)
	assert_true(main.result.visible)
	assert_true(s.ledger_snap.crossed)
	await get_tree().create_timer(0.2).timeout
	assert_ne(main.result.position, Vector2.ZERO, "the result screen is shaking")
	await get_tree().create_timer(LedgerSnap.SHAKE_TIME + 0.2).timeout
	assert_eq(main.result.position, Vector2.ZERO, "and settles")


# --- pack art feedback ------------------------------------------------------------------

func test_a_grab_cue_spawns_golden_bubbles_that_play_out():
	var main := await _main()
	main.game._cue_visuals(FeedbackCues.GRAB)
	assert_gte(main.game._fx.size(), 1)
	await get_tree().create_timer(PackArt.fx_duration("bubbles") + 0.3).timeout
	assert_eq(main.game._fx.size(), 0)


func test_moving_spawns_bubbles_and_a_denied_move_hurts_the_diver_briefly():
	var main := await _main()
	main.game._cue_visuals(FeedbackCues.MOVE)
	assert_eq(main.game._fx[0].name, "bubbles")
	main.game._cue_visuals(FeedbackCues.DENIED)
	assert_eq(DiverPose.pick(main.game.diver_row, main.game._hurt_left), DiverPose.HURT)
	await get_tree().create_timer(DiverPose.HURT_TIME + 0.2).timeout
	assert_eq(DiverPose.pick(float(roundi(main.game.diver_row)), main.game._hurt_left), DiverPose.SWIM)


func test_a_blackout_cue_blows_a_big_blast_at_the_diver():
	var main := await _main()
	main.game._cue_visuals(FeedbackCues.BLACKOUT)
	assert_eq(main.game._fx[0].name, "big_explosion")


func test_a_grab_also_pops_a_pick_sparkle():
	var main := await _main()
	main.game._cue_visuals(FeedbackCues.GRAB)
	var names: Array = main.game._fx.map(func(fx: Dictionary) -> String: return fx.name)
	assert_has(names, "pick_feedback")


func test_without_the_pack_cues_still_work_and_spawn_no_fx():
	var saved_root := PackArt.root
	PackArt.root = "res://assets/does-not-exist/"
	PackArt.reset()
	var main := await _main()
	main.game._cue_visuals(FeedbackCues.GRAB)
	main.game._cue_visuals(FeedbackCues.MOVE)
	await wait_process_frames(3)
	assert_eq(main.game._fx.size(), 0)
	PackArt.root = saved_root
	PackArt.reset()
