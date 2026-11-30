extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _session(seed_value: int = 5) -> GameSession:
	return GameSession.new(seed_value)


## Ends the current dive at once: the diver is at the submarine with `loot`.
func _extract_with(session: GameSession, loot: Array[Treasure]) -> void:
	var tr := session.resolver()
	tr.set_carried(loot)
	tr.resolve_arrival_at_sub()
	session.finish_dive_if_over()


func _blackout_with(session: GameSession, loot: Array[Treasure]) -> void:
	var tr := session.resolver()
	tr.depth = 3
	tr.set_carried(loot)
	tr.o2 = 1
	tr.apply_oxygen_drain()
	session.finish_dive_if_over()


func test_a_new_session_starts_dive_one_at_the_submarine():
	var session := _session()
	assert_eq(session.screen, GameSession.SCREEN_DIVING)
	assert_eq(session.run.state.dive_number, 1)
	assert_eq(session.resolver().depth, 0)
	assert_eq(session.resolver().trench_end(), 24)


func test_the_same_seed_gives_the_same_trench_and_a_different_seed_does_not():
	var a := Factory.describe(_session(4).resolver().trench)
	assert_eq(a, Factory.describe(_session(4).resolver().trench))
	assert_ne(a, Factory.describe(_session(5).resolver().trench))


func test_taps_forward_to_the_planner_and_a_committed_turn_announces_its_cues():
	var session := _session()
	var heard := []
	session.turn_resolved.connect(func(report, cues): heard.append([report.legal, cues.duplicate()]))
	session.planner.tap_card(5)
	var target: TurnPlanner.Destination = session.planner.destinations()[0]
	var report := session.tap_destination(target)
	assert_true(report.legal)
	assert_eq(heard.size(), 1)
	assert_true(heard[0][0])
	assert_true((heard[0][1] as Array).has(FeedbackCues.SHIFT))
	assert_true((heard[0][1] as Array).has(FeedbackCues.MOVE))


func test_a_selection_tap_commits_nothing_and_stays_silent():
	var session := _session()
	var heard := []
	session.turn_resolved.connect(func(report, cues): heard.append(1))
	assert_null(session.tap_card(5))
	assert_eq(heard.size(), 0)


func test_extracting_banks_the_loot_and_opens_the_shop():
	var session := _session()
	var screens := []
	session.screen_changed.connect(func(screen): screens.append(screen))
	_extract_with(session, [Treasure.of_tier(2, 8), Treasure.of_tier(3, 13)] as Array[Treasure])
	assert_eq(session.run.state.banked_points, 21)
	assert_eq(session.screen, GameSession.SCREEN_SHOP)
	assert_eq(screens, [GameSession.SCREEN_SHOP])
	assert_eq(session.last_dive.outcome, TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(session.last_dive.points_banked, 21)
	assert_eq(session.last_dive.points_lost, 0)


func test_a_blackout_loses_the_haul_and_still_opens_the_shop():
	var session := _session()
	_blackout_with(session, [Treasure.of_tier(3, 13)] as Array[Treasure])
	assert_eq(session.screen, GameSession.SCREEN_SHOP)
	assert_eq(session.last_dive.outcome, TurnResolver.OUTCOME_BLACKOUT)
	assert_eq(session.last_dive.points_banked, 0)
	assert_eq(session.last_dive.points_lost, 13)
	assert_eq(session.run.state.banked_points, 0)


func test_the_shop_offers_three_unowned_gear_items_and_sells_them():
	var session := _session()
	_extract_with(session, [Treasure.of_tier(4, 26), Treasure.of_tier(4, 26)] as Array[Treasure])
	assert_eq(session.shop_offers.size(), 3)
	var id := session.shop_offers[0]
	var cost: int = PassiveGear.COSTS[id]
	assert_true(session.buy_gear(id))
	assert_eq(session.run.state.banked_points, 52 - cost)
	assert_true(session.run.state.has_gear(id))


func test_upgrades_are_sold_through_the_session():
	var session := _session()
	_extract_with(session, [Treasure.of_tier(4, 26)] as Array[Treasure])
	assert_true(session.buy_upgrade(ConveyorState.ID_PROPELLERS)) # 8 of 26
	assert_eq(session.run.state.level_of(ConveyorState.ID_PROPELLERS), 2)
	assert_true(session.buy_upgrade(ConveyorState.ID_TOW)) # 12 of the 18 left
	assert_false(session.buy_upgrade(ConveyorState.ID_SALVAGE), "6 left, the third upgrade costs 16")


func test_the_shop_is_closed_while_diving():
	var session := _session()
	session.run.state.banked_points = 100
	assert_false(session.buy_upgrade(ConveyorState.ID_PROPELLERS))
	assert_false(session.buy_gear(PassiveGear.AUX_O2_TANK))


func test_continuing_from_the_shop_starts_the_next_dive_on_a_collapsed_trench():
	var session := _session()
	var length_before := session.resolver().trench_end()
	var tr := session.resolver()
	var tile := tr.trench.tile_at(1, tr.lane_choices)
	tile.empty_sand = true
	tile.treasures.clear()
	_extract_with(session, [] as Array[Treasure])
	assert_true(session.continue_from_shop())
	assert_eq(session.screen, GameSession.SCREEN_DIVING)
	assert_eq(session.run.state.dive_number, 2)
	assert_eq(session.resolver().trench_end(), length_before - 1, "the emptied tile collapsed")
	assert_false(session.continue_from_shop(), "not in the shop any more")


func test_after_the_third_dive_the_run_ends_with_a_quota_tier():
	var session := _session()
	for _i in 2:
		_extract_with(session, [] as Array[Treasure])
		session.continue_from_shop()
	_extract_with(session, [Treasure.of_tier(4, 26), Treasure.of_tier(4, 26)] as Array[Treasure])
	assert_eq(session.screen, GameSession.SCREEN_RESULT)
	assert_eq(session.final_tier(), Quota.BRONZE)
	assert_false(session.continue_from_shop())


func test_gadget_offers_are_resolved_through_the_session():
	var session := _session()
	session.run.state.hand.offer([Gadgets.REVERSE_GEAR, Gadgets.SPARE_O2_CANISTER] as Array[String], 1)
	assert_eq(session.pending_offer(), [Gadgets.REVERSE_GEAR, Gadgets.SPARE_O2_CANISTER] as Array[String])
	assert_true(session.choose_offer([1] as Array[int]))
	assert_eq(session.run.state.hand.gadgets, [Gadgets.SPARE_O2_CANISTER] as Array[String])
	assert_eq(session.pending_offer(), [] as Array[String])


func test_restart_begins_a_fresh_run():
	var session := _session()
	_extract_with(session, [Treasure.of_tier(2, 8)] as Array[Treasure])
	session.restart(9)
	assert_eq(session.screen, GameSession.SCREEN_DIVING)
	assert_eq(session.run.state.banked_points, 0)
	assert_eq(session.run.state.dive_number, 1)


func test_a_whole_run_can_be_played_through_the_session_alone():
	var session := _session(11)
	for dive in 3:
		assert_eq(session.screen, GameSession.SCREEN_DIVING, "dive %d" % (dive + 1))
		session.planner.tap_card(5)
		var down: TurnPlanner.Destination = session.planner.destinations().filter(func(d): return d.depth == 1)[0]
		assert_true(session.tap_destination(down).legal)
		# Propellers is now in slot 1 (strength 1), enough to climb the single row home.
		var slot := session.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
		session.planner.tap_card(slot)
		var home: TurnPlanner.Destination = session.planner.destinations().filter(func(d): return d.is_submarine)[0]
		assert_true(session.tap_destination(home).legal)
		if dive < 2:
			assert_eq(session.screen, GameSession.SCREEN_SHOP)
			assert_true(session.continue_from_shop())
	assert_eq(session.screen, GameSession.SCREEN_RESULT)
	assert_eq(session.final_tier(), Quota.DEFEAT)


func test_new_run_moves_on_to_the_next_seed():
	var session := _session(20)
	var first := Factory.describe(session.resolver().trench)
	session.new_run()
	assert_eq(session.seed_value, 21)
	assert_ne(Factory.describe(session.resolver().trench), first)
	assert_eq(session.screen, GameSession.SCREEN_DIVING)


func test_the_planner_survives_a_restart_and_follows_the_new_dive():
	var session := _session(30)
	var planner := session.planner
	session.restart(31)
	assert_same(session.planner, planner, "views stay connected to the same planner")
	assert_same(planner.dive, session.resolver())
