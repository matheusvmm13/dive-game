extends GutTest

## The bot plays through the same session/planner calls a player's taps reach,
## so a complete level here proves the whole flow (previews, destinations, Salvage
## Press, tool offers, dives, result) works end to end.

const Factory := preload("res://tests/support/trench_factory.gd")
const SEEDS := [1, 2, 3, 4, 5, 6]
const MAX_STEPS := 900


func _play(seed_value: int) -> Dictionary:
	var session := GameSession.new(seed_value)
	var bot := DemoBot.new(session)
	var steps := 0
	var presses := 0
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		var before := session.screen
		var label := bot.step()
		assert_ne(label, DemoBot.STUCK, "seed %d step %d" % [seed_value, steps])
		if label == DemoBot.STUCK:
			break
		if before == GameSession.SCREEN_WORKBENCH:
			presses += 1
		steps += 1
	return {"session": session, "steps": steps, "presses": presses}


func test_the_bot_finishes_a_level_on_every_seed():
	for seed_value in SEEDS:
		var result := _play(seed_value)
		var session: GameSession = result.session
		assert_eq(session.screen, GameSession.SCREEN_RESULT, "seed %d reached the result screen" % seed_value)
		assert_true(result.steps < MAX_STEPS, "seed %d did not loop forever" % seed_value)
		assert_true(session.run.state.dive_number <= session.run.state.level.dives)


func test_the_bot_scores_points_and_uses_the_press_somewhere():
	var points := 0
	var presses := 0
	for seed_value in SEEDS:
		var result := _play(seed_value)
		points += result.session.run.state.archive_points
		presses += result.presses
	assert_gt(points, 0)
	assert_gt(presses, 0)


func test_a_plan_selects_in_the_ui_before_the_commit():
	var session := GameSession.new(3)
	var bot := DemoBot.new(session)
	var label := bot.plan()
	assert_ne(label, "")
	assert_true(session.planner.has_selection(), "the preview is on screen between plan and commit")
	assert_eq(session.resolver().depth, 0, "nothing has happened yet")
	assert_ne(bot.commit(), DemoBot.STUCK)
	assert_true(session.resolver().depth > 0)


func test_the_bot_resolves_gadget_offers_and_keeps_playing():
	var session := GameSession.new(4)
	session.run.state.hand.offer([Tools.REVERSE_GEAR, Tools.SPARE_TANK] as Array[String], 2)
	var bot := DemoBot.new(session)
	bot.step()
	assert_false(session.run.state.hand.has_pending_offer())
	assert_eq(session.run.state.hand.tools.size(), 2)


func _bench_with(session: GameSession, points: Array) -> void:
	var loot: Array[Treasure] = []
	for dots_and_points in points:
		loot.append(Treasure.of_dots(dots_and_points.x, dots_and_points.y))
	session.resolver().set_carried(loot)
	session.resolver().extracted = true
	session.finish_dive_if_over()


func test_the_bot_banks_the_biggest_relics_until_the_dive_is_on_pace_and_melts_the_surplus():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(2, 20)
	_bench_with(session, [Vector2i(1, 2), Vector2i(3, 8), Vector2i(2, 5), Vector2i(4, 13)])
	var bench := session.bench()
	var label := DemoBot.new(session).step()
	assert_eq(label, "press")
	assert_eq(session.screen, GameSession.SCREEN_DIVING, "the press confirmed and the next dive began")
	assert_eq(session.run.state.archive_points, 13, "the 13 clears the pace of 10 for dive 1 of 2")
	assert_eq(bench.melt_count(), 3)
	assert_eq(bench.bank_count(), 1)


func test_on_the_last_dive_the_bot_banks_whatever_it_needs_for_the_quota():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(1, 20)
	_bench_with(session, [Vector2i(5, 19), Vector2i(1, 2), Vector2i(2, 5)])
	DemoBot.new(session).step()
	assert_eq(session.run.state.archive_points, 24, "the 19 is short of 20, so the 5 is banked too and the 2 melted")
	assert_true(session.won())


func test_the_bot_never_melts_when_it_is_behind_the_pace():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(3, 99)
	_bench_with(session, [Vector2i(1, 2), Vector2i(2, 5)])
	var bench := session.bench()
	DemoBot.new(session).step()
	assert_eq(bench.melt_count(), 0)
	assert_eq(session.run.state.archive_points, 7)


func test_the_bot_prefers_lasting_picks_over_gadgets_when_it_melts():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(2, 4)
	_bench_with(session, [Vector2i(3, 8), Vector2i(5, 19)])
	var bench := session.bench()
	DemoBot.new(session).step()
	var picked := bench.picked(0)
	assert_not_null(picked)
	var tray := bench.tray(0)
	var has_lasting := tray.any(func(card: RewardCard) -> bool: return card.kind != RewardCard.Kind.GADGET)
	assert_true(has_lasting, "a better tray always holds a lasting option")
	assert_ne(picked.kind, RewardCard.Kind.GADGET)


func test_the_bot_continues_after_a_blackout():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(3, 99)
	session.resolver().blacked_out = true
	session.finish_dive_if_over()
	assert_eq(session.screen, GameSession.SCREEN_INTERMISSION)
	assert_eq(DemoBot.new(session).step(), "continue")
	assert_eq(session.screen, GameSession.SCREEN_DIVING)


func test_the_bot_stops_at_the_result_screen():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(1, 99)
	session.resolver().blacked_out = true
	session.finish_dive_if_over()
	assert_eq(session.screen, GameSession.SCREEN_RESULT)
	assert_eq(DemoBot.new(session).step(), DemoBot.DONE)


func test_the_bot_defaults_are_the_careful_player_the_quotas_were_calibrated_against():
	var bot := DemoBot.new(GameSession.new(1))
	assert_eq([bot.depth_cap_base, bot.depth_cap_step], [6, 0])
	assert_eq(bot.return_margin, DemoBot.RETURN_MARGIN)


# --- the reference bot rules of GDD section 10.3 --------------------------------------

func _dive_session(spec: String, depth: int, o2: int) -> GameSession:
	var session := GameSession.new(5)
	session.start_stratum(5, 1)
	var dive := session.resolver()
	dive.trench = Factory.trench(spec)
	dive.depth = depth
	dive.o2 = o2
	return session


func test_b1_and_b2_the_careful_bot_caps_at_depth_six_and_the_reckless_one_climbs_by_three():
	var session := GameSession.new(1)
	var careful := DemoBot.new(session)
	var reckless := DemoBot.new(session)
	reckless.depth_cap_base = 5
	reckless.depth_cap_step = 3
	var caps_careful: Array[int] = []
	var caps_reckless: Array[int] = []
	for dive_number in range(1, 5):
		session.run.state.dive_number = dive_number
		caps_careful.append(careful._depth_cap())
		caps_reckless.append(reckless._depth_cap())
	assert_eq(caps_careful, [6, 6, 6, 6] as Array[int])
	assert_eq(caps_reckless, [5, 8, 11, 14] as Array[int])


func test_b11_the_likely_tier_of_a_hidden_relic_follows_its_zone_with_ties_going_up():
	var tiers: Array[int] = []
	for depth in [1, 4, 5, 10, 11, 16, 17, 18]:
		tiers.append(DemoBot.likely_tier(depth))
	assert_eq(tiers, [1, 1, 3, 3, 4, 4, 5, 5] as Array[int])


func test_b4_the_turnaround_threshold_is_half_the_depth_times_the_drain_plus_five():
	var session := _dive_session("....", 4, 25)
	var bot := DemoBot.new(session)
	var dive := session.resolver()
	assert_eq(bot._turnaround_o2(dive), 2 * dive.next_turn_drain() + 5)


func test_b4_the_bot_adds_two_oxygen_per_toxic_pocket_above_the_diver_and_none_for_the_tile_it_stands_on():
	var session := _dive_session("....", 4, 25)
	var dive := session.resolver()
	var bot := DemoBot.new(session)
	var plain := bot._turnaround_o2(dive)
	dive.trench.tile_at(2).has_toxic_pocket = true
	dive.trench.tile_at(3).has_toxic_pocket = true
	assert_eq(bot._turnaround_o2(dive), plain + 2 * TurnResolver.TOXIC_OXYGEN, "two pockets above depth 4")
	dive.trench.tile_at(4).has_toxic_pocket = true
	assert_eq(bot._turnaround_o2(dive), plain + 2 * TurnResolver.TOXIC_OXYGEN, "the pocket under the diver is not entered again")
	dive.trench.tile_at(1).has_toxic_pocket = true
	dive.depth = 3
	assert_eq(bot._toxic_oxygen_above(dive), 2 * TurnResolver.TOXIC_OXYGEN, "at depth 3 only the pockets at 1 and 2 are above")


func test_b4_the_bot_heads_home_at_the_threshold_but_not_above_it():
	var session := _dive_session("....", 4, 25)
	var bot := DemoBot.new(session)
	var dive := session.resolver()
	assert_false(bot._heading_home(dive))
	dive.o2 = bot._turnaround_o2(dive)
	assert_true(bot._heading_home(dive))


func test_b11_the_bot_does_not_lift_a_hidden_relic_that_its_strength_may_not_cover():
	var session := _dive_session("....2", 5, 25)
	var dive := session.resolver()
	dive.conveyor.slots = ["salvage", "rebreather", "tow_cable", "sonar", "propellers"] as Array[String]
	var bot := DemoBot.new(session)
	assert_eq(bot._plan_salvage(dive), "", "slot 1 reaches 1 and the likely tier at depth 5 is 3")
	dive.conveyor.slots = ["rebreather", "tow_cable", "salvage", "sonar", "propellers"] as Array[String]
	assert_eq(bot._plan_salvage(dive), "grab loot", "slot 3 reaches 3")


func test_b11_a_revealed_relic_needs_only_its_shown_tier():
	var session := _dive_session("....2", 5, 25)
	var dive := session.resolver()
	dive.current_tile().revealed = true
	dive.conveyor.slots = ["rebreather", "salvage", "tow_cable", "sonar", "propellers"] as Array[String]
	assert_eq(DemoBot.new(session)._plan_salvage(dive), "grab loot", "slot 2 reaches the shown 2")


func test_b5_the_bot_spends_the_fewest_power_cells_that_lift_the_relic():
	var session := _dive_session("....3", 5, 25)
	var dive := session.resolver()
	dive.current_tile().revealed = true
	dive.conveyor.slots = ["rebreather", "tow_cable", "sonar", "salvage", "propellers"] as Array[String]
	dive.conveyor.power_cells = 3
	var bot := DemoBot.new(session)
	assert_eq(bot._plan_salvage(dive), "grab loot")
	assert_eq(session.planner.power_cells, 0, "slot 4 already reaches 3")
	dive.conveyor.slots = ["salvage", "rebreather", "tow_cable", "sonar", "propellers"] as Array[String]
	assert_eq(bot._plan_salvage(dive), "grab loot")
	assert_eq(session.planner.power_cells, 2, "slot 1 plus 2 Power Cells reaches 3")


func test_b14_the_bot_plays_spare_tank_at_the_threshold_and_not_above_it():
	var session := _dive_session("....", 4, 25)
	var dive := session.resolver()
	session.run.state.hand.add(Tools.SPARE_TANK)
	var bot := DemoBot.new(session)
	bot._prepare()
	assert_eq(session.planner.tool_id, "")
	dive.o2 = bot._turnaround_o2(dive)
	bot._prepare()
	assert_eq(session.planner.tool_id, String(Tools.SPARE_TANK))


func test_b14_thermal_siphon_replaces_spare_tank_next_to_a_vent():
	var session := _dive_session("...v.", 3, 25)
	var dive := session.resolver()
	session.run.state.hand.add(Tools.SPARE_TANK)
	session.run.state.hand.add(Tools.THERMAL_SIPHON)
	var bot := DemoBot.new(session)
	dive.o2 = bot._turnaround_o2(dive)
	bot._prepare()
	assert_eq(session.planner.tool_id, String(Tools.THERMAL_SIPHON))
	assert_ne(session.planner.tool_id, String(Tools.SPARE_TANK))


func test_b13_a_tray_is_ranked_affinity_tool_then_upgrade_then_max_o2_then_power_cell_then_any_tool():
	var tray: Array[RewardCard] = [
		RewardCard.tool(Tools.PING), RewardCard.suit_power_cell(), RewardCard.suit_o2(),
		RewardCard.upgrade("salvage"), RewardCard.tool(Tools.SPARE_TANK),
	]
	var ranks: Array[int] = []
	for card in tray:
		ranks.append(DemoBot._tray_rank(card, Tools.SPARE_TANK))
	assert_eq(ranks, [4, 3, 2, 1, 0] as Array[int])


func test_b12_the_bot_scraps_the_lowest_relics_first_and_banks_the_highest():
	var session := GameSession.new(2)
	session.run.state.level = StratumConfig.new(2, 10)
	_bench_with(session, [Vector2i(1, 2), Vector2i(2, 5), Vector2i(3, 8), Vector2i(4, 13)])
	var bench := session.bench()
	DemoBot.new(session).step()
	assert_eq(session.run.state.archive_points, 13, "only the 13 clears the pace of 5")
	assert_eq(bench.melt_count(), 3)
