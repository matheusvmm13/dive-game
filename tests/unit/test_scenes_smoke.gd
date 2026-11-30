extends GutTest

## The scenes are thin, but they still have to load, draw and take input
## without errors. These drive the real nodes with real input events.

const Factory := preload("res://tests/support/trench_factory.gd")


func _main() -> Control:
	var main: Control = load("res://src/ui/Main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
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
	assert_false(main.shop.visible)
	assert_false(main.result.visible)
	await wait_process_frames(3)
	assert_eq(main.session.screen, GameSession.SCREEN_DIVING)


func test_a_real_tap_sequence_takes_the_first_dive_step():
	var main := await _main()
	_click(main.game, _centre(UiMetrics.slot_rect(5)))
	await wait_process_frames(2)
	assert_eq(main.session.planner.slot, 5)
	_click(main.game, _centre(UiMetrics.tile_rect(2, TrenchLayout.CENTRE, 0)))
	await wait_process_frames(3)
	assert_true(main.session.resolver().depth > 0, "the diver left the submarine")
	assert_false(main.session.planner.has_selection())


func test_the_trench_scrolls_with_the_diver_and_keeps_drawing():
	var main := await _main()
	main.session.resolver().depth = 18
	main.game.diver_row = 18.0
	await wait_process_frames(3)
	assert_eq(main.session.screen, GameSession.SCREEN_DIVING)


func test_every_screen_draws_without_errors():
	var main := await _main()
	main.session.resolver().set_carried([Treasure.of_tier(3, 13), Treasure.of_tier(4, 22)] as Array[Treasure])
	main.session.resolver().resolve_arrival_at_sub()
	main.session.finish_dive_if_over()
	await wait_process_frames(3)
	assert_true(main.shop.visible)
	_click(main.shop, _centre(UiMetrics.shop_next_rect()))
	await wait_process_frames(2)
	assert_true(main.game.visible)
	for _i in 2:
		main.session.resolver().resolve_arrival_at_sub()
		main.session.finish_dive_if_over()
		await wait_process_frames(2)
		main.session.continue_from_shop()
	main.session.resolver().resolve_arrival_at_sub()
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
	s.planner.tap_recycle(3)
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
	s.resolver().o2 = 3
	s.planner.tap_recycle(3)
	s.tap_recycle(3)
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
