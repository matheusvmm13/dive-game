extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const PROPS := ConveyorState.ID_PROPELLERS


func _session() -> GameSession:
	return GameSession.new(3)


func _first_descent(session: GameSession, depth: int) -> void:
	session.planner.tap_card(5)
	var d: TurnPlanner.Destination = session.planner.destinations().filter(func(x): return x.depth == depth)[0]
	session.tap_destination(d)


func test_tapping_a_slot_selects_then_confirms():
	var s := _session()
	_first_descent(s, 4)
	var breather := s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1
	assert_null(TapRouter.conveyor_tap(s, breather, false))
	assert_eq(s.planner.slot, breather)
	var report := TapRouter.conveyor_tap(s, breather, false)
	assert_true(report.legal)


func test_tapping_a_recycle_tab_previews_recycling():
	var s := _session()
	_first_descent(s, 4)
	assert_null(TapRouter.conveyor_tap(s, 4, true))
	assert_true(s.planner.recycling)


func test_tapping_a_highlighted_row_moves_there():
	var s := _session()
	s.planner.tap_card(5)
	var report := TapRouter.trench_tap(s, 1, TrenchLayout.CENTRE) # row 1 never holds a hazard
	assert_true(report.legal)
	assert_eq(s.resolver().depth, 1)


func test_tapping_the_submarine_row_heads_home():
	var s := _session()
	_first_descent(s, 1)
	var slot := s.resolver().conveyor.slots.find(PROPS) + 1
	s.planner.tap_card(slot)
	TapRouter.trench_tap(s, 0, TrenchLayout.CENTRE)
	assert_eq(s.screen, GameSession.SCREEN_SHOP)


func test_tapping_empty_water_cancels_the_selection():
	var s := _session()
	s.planner.tap_card(5)
	assert_null(TapRouter.trench_tap(s, 20, TrenchLayout.LEFT_LANE))
	assert_false(s.planner.has_selection())
	assert_eq(s.resolver().depth, 0)


func test_a_tile_gadget_takes_the_tapped_tile():
	var s := _session()
	_first_descent(s, 2)
	s.run.state.hand.add(Gadgets.MAGNETIC_GRAPPLE)
	s.planner.toggle_gadget(Gadgets.MAGNETIC_GRAPPLE)
	assert_null(TapRouter.trench_tap(s, 3, TrenchLayout.CENTRE))
	assert_true(s.planner.gadget_ready())
	var cell: TrenchLayout.Cell = TrenchLayout.cells(s.resolver()).filter(func(c): return c.depth == 3 and c.column == TrenchLayout.CENTRE)[0]
	assert_eq(s.planner.gadget_tile, cell.flat_index)


func test_tray_gadget_buttons_arm_the_gadget_in_that_position():
	var s := _session()
	s.run.state.hand.add(Gadgets.REVERSE_GEAR)
	s.run.state.hand.add(Gadgets.SPARE_O2_CANISTER)
	TapRouter.tray_tap(s, UiMetrics.BTN_GADGET, 1)
	assert_eq(s.planner.gadget_id, Gadgets.SPARE_O2_CANISTER)
	TapRouter.tray_tap(s, UiMetrics.BTN_GADGET, 1)
	assert_eq(s.planner.gadget_id, "")
	TapRouter.tray_tap(s, UiMetrics.BTN_GADGET, 2)
	assert_eq(s.planner.gadget_id, "", "there is no third gadget")


func test_battery_buttons_toggle_between_that_spend_and_none():
	var s := _session()
	TapRouter.tray_tap(s, UiMetrics.BTN_BATTERY, 2)
	assert_eq(s.planner.batteries, 2)
	TapRouter.tray_tap(s, UiMetrics.BTN_BATTERY, 2)
	assert_eq(s.planner.batteries, 0)
	TapRouter.tray_tap(s, UiMetrics.BTN_BATTERY, 1)
	TapRouter.tray_tap(s, UiMetrics.BTN_BATTERY, 2)
	assert_eq(s.planner.batteries, 2)


func test_the_mode_button_cycles_salvage_between_grab_and_drops():
	var s := _session()
	_first_descent(s, 4)
	s.resolver().set_carried(Factory.weighted(3))
	s.planner.tap_card(s.resolver().conveyor.slots.find(ConveyorState.ID_SALVAGE) + 1)
	assert_eq(TapRouter.mode_label(s), "GRAB")
	TapRouter.tray_tap(s, UiMetrics.BTN_MODE, 0)
	assert_eq(TapRouter.mode_label(s), "DROP 1")
	TapRouter.tray_tap(s, UiMetrics.BTN_MODE, 0)
	assert_eq(TapRouter.mode_label(s), "DROP 2")
	TapRouter.tray_tap(s, UiMetrics.BTN_MODE, 0)
	assert_eq(TapRouter.mode_label(s), "DROP 3")
	TapRouter.tray_tap(s, UiMetrics.BTN_MODE, 0)
	assert_eq(TapRouter.mode_label(s), "GRAB")


func test_the_mode_button_is_blank_for_cards_without_options():
	var s := _session()
	_first_descent(s, 4)
	s.planner.tap_card(s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1)
	assert_eq(TapRouter.mode_label(s), "")


func test_the_mode_button_cycles_the_quick_hook_when_available():
	var s := _session()
	_first_descent(s, 4)
	s.run.state.card_levels[ConveyorState.ID_TOW] = 2
	s.resolver().conveyor.slots = [ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR, PROPS, ConveyorState.ID_TOW] as Array[String]
	s.planner.tap_card(5)
	assert_eq(TapRouter.mode_label(s), "HOOK -")
	TapRouter.tray_tap(s, UiMetrics.BTN_MODE, 0)
	assert_eq(TapRouter.mode_label(s), "HOOK GRAB")
	TapRouter.tray_tap(s, UiMetrics.BTN_MODE, 0)
	assert_eq(TapRouter.mode_label(s), "HOOK ⚡")


func test_tapping_carried_loot_names_a_treasure_for_the_ballast_balloon():
	var s := _session()
	_first_descent(s, 2)
	s.resolver().set_carried([Treasure.of_tier(4, 22)] as Array[Treasure])
	s.run.state.hand.add(Gadgets.BALLAST_BALLOON)
	s.planner.toggle_gadget(Gadgets.BALLAST_BALLOON)
	TapRouter.loot_tap(s, 0)
	assert_true(s.planner.gadget_ready())


func test_the_confirm_banner_commits_a_non_targeted_play():
	var s := _session()
	_first_descent(s, 4)
	s.planner.tap_card(s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1)
	var report := TapRouter.confirm_tap(s)
	assert_true(report.legal)
	assert_false(s.planner.has_selection())
