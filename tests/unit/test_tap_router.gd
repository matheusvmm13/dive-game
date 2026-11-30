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
	assert_eq(TapRouter.mode_label(s), "HOOK BATT")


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


# --- whole-screen dispatch -----------------------------------------------------------

func _pos_of_slot(slot: int) -> Vector2:
	var rect := UiMetrics.slot_rect(slot)
	return rect.position + rect.size / 2.0


func test_a_tap_on_a_conveyor_card_selects_it():
	var s := _session()
	TapRouter.screen_tap(s, _pos_of_slot(5), 0)
	assert_eq(s.planner.slot, 5)


func test_a_tap_on_a_recycle_tab_selects_recycling():
	var s := _session()
	_first_descent(s, 4)
	var tab := UiMetrics.recycle_tab_rect(3)
	TapRouter.screen_tap(s, tab.position + tab.size / 2.0, 0)
	assert_true(s.planner.recycling)
	assert_eq(s.planner.slot, 3)


func test_a_tap_on_a_highlighted_tile_moves_and_a_tap_on_the_tray_arms_a_gadget():
	var s := _session()
	s.planner.tap_card(5)
	var tile := UiMetrics.tile_rect(1, TrenchLayout.CENTRE, 0)
	assert_true(TapRouter.screen_tap(s, tile.position + tile.size / 2.0, 0).legal)
	s.run.state.hand.add(Gadgets.REVERSE_GEAR)
	var button := UiMetrics.gadget_rect(0)
	assert_null(TapRouter.screen_tap(s, button.position + button.size / 2.0, 0))
	assert_eq(s.planner.gadget_id, Gadgets.REVERSE_GEAR)


func test_a_tap_on_the_confirm_banner_commits_only_when_confirmable():
	var s := _session()
	_first_descent(s, 4)
	var banner := UiMetrics.confirm_rect()
	var centre := banner.position + banner.size / 2.0
	assert_null(TapRouter.screen_tap(s, centre, 0), "nothing selected, so the banner is not there")
	s.planner.tap_card(s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1)
	assert_true(TapRouter.screen_tap(s, centre, 0).legal)


func test_a_tap_on_a_loot_bubble_names_a_treasure():
	var s := _session()
	_first_descent(s, 2)
	s.resolver().set_carried([Treasure.of_tier(4, 22)] as Array[Treasure])
	s.run.state.hand.add(Gadgets.BALLAST_BALLOON)
	s.planner.toggle_gadget(Gadgets.BALLAST_BALLOON)
	var bubble := UiMetrics.loot_rect(0)
	TapRouter.screen_tap(s, bubble.position + bubble.size / 2.0, 0)
	assert_true(s.planner.gadget_ready())


# --- shop, result and offers ---------------------------------------------------------------

func _in_shop(points: Array[Treasure]) -> GameSession:
	var s := _session()
	s.resolver().set_carried(points)
	s.resolver().resolve_arrival_at_sub()
	s.finish_dive_if_over()
	return s


func _centre_of(rect: Rect2) -> Vector2:
	return rect.position + rect.size / 2.0


func test_tapping_an_upgrade_row_buys_it():
	var s := _in_shop([Treasure.of_tier(4, 26)] as Array[Treasure])
	assert_true(TapRouter.shop_tap(s, _centre_of(UiMetrics.shop_upgrade_rect(4)))) # Propellers is slot 5's card
	assert_eq(s.run.state.level_of(ConveyorState.DEFAULT_ORDER[4]), 2)


func test_tapping_a_gear_row_buys_it_and_a_poor_tap_does_nothing():
	var s := _in_shop([Treasure.of_tier(4, 26), Treasure.of_tier(4, 26)] as Array[Treasure])
	var id := s.shop_offers[1]
	assert_true(TapRouter.shop_tap(s, _centre_of(UiMetrics.shop_gear_rect(1))))
	assert_true(s.run.state.has_gear(id))
	var poor := _in_shop([] as Array[Treasure])
	assert_false(TapRouter.shop_tap(poor, _centre_of(UiMetrics.shop_upgrade_rect(0))))


func test_the_next_dive_button_returns_to_diving():
	var s := _in_shop([] as Array[Treasure])
	assert_true(TapRouter.shop_tap(s, _centre_of(UiMetrics.shop_next_rect())))
	assert_eq(s.screen, GameSession.SCREEN_DIVING)


func test_the_result_button_starts_a_new_run_with_a_new_trench():
	var s := _session()
	var first := Factory.describe(s.resolver().trench)
	s.run.state.dive_number = 3
	TapRouter.result_tap(s, _centre_of(UiMetrics.result_button_rect()))
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.run.state.dive_number, 1)
	assert_ne(Factory.describe(s.resolver().trench), first)


func test_offer_taps_keep_discard_and_finish():
	var s := _session()
	s.run.state.hand.offer([Gadgets.REVERSE_GEAR, Gadgets.SPARE_O2_CANISTER] as Array[String], 1)
	var model := OfferModel.new(s)
	assert_false(TapRouter.offer_tap(model, _centre_of(UiMetrics.offer_option_rect(1))))
	assert_eq(model.kept, [1] as Array[int])
	assert_true(TapRouter.offer_tap(model, _centre_of(UiMetrics.offer_done_rect())))
	assert_eq(s.run.state.hand.gadgets, [Gadgets.SPARE_O2_CANISTER] as Array[String])
