extends GutTest

## The bot plays through the same session/planner calls a player's taps reach,
## so a complete level here proves the whole flow (previews, destinations, Salvage
## Press, gadget offers, dives, result) works end to end.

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
		points += result.session.run.state.research_points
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
	session.run.state.hand.offer([Gadgets.REVERSE_GEAR, Gadgets.SPARE_O2_CANISTER] as Array[String], 2)
	var bot := DemoBot.new(session)
	bot.step()
	assert_false(session.run.state.hand.has_pending_offer())
	assert_eq(session.run.state.hand.gadgets.size(), 2)


func _bench_with(session: GameSession, points: Array) -> void:
	var loot: Array[Treasure] = []
	for dots_and_points in points:
		loot.append(Treasure.of_dots(dots_and_points.x, dots_and_points.y))
	session.resolver().set_carried(loot)
	session.resolver().extracted = true
	session.finish_dive_if_over()


func test_the_bot_banks_the_biggest_relics_until_the_dive_is_on_pace_and_melts_the_surplus():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(2, 20)
	_bench_with(session, [Vector2i(1, 2), Vector2i(3, 8), Vector2i(2, 5), Vector2i(4, 13)])
	var bench := session.workbench()
	var label := DemoBot.new(session).step()
	assert_eq(label, "press")
	assert_eq(session.screen, GameSession.SCREEN_DIVING, "the press confirmed and the next dive began")
	assert_eq(session.run.state.research_points, 13, "the 13 clears the pace of 10 for dive 1 of 2")
	assert_eq(bench.melt_count(), 3)
	assert_eq(bench.bank_count(), 1)


func test_on_the_last_dive_the_bot_banks_whatever_it_needs_for_the_quota():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(1, 20)
	_bench_with(session, [Vector2i(5, 19), Vector2i(1, 2), Vector2i(2, 5)])
	DemoBot.new(session).step()
	assert_eq(session.run.state.research_points, 24, "the 19 is short of 20, so the 5 is banked too and the 2 melted")
	assert_true(session.won())


func test_the_bot_never_melts_when_it_is_behind_the_pace():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(3, 99)
	_bench_with(session, [Vector2i(1, 2), Vector2i(2, 5)])
	var bench := session.workbench()
	DemoBot.new(session).step()
	assert_eq(bench.melt_count(), 0)
	assert_eq(session.run.state.research_points, 7)


func test_the_bot_prefers_lasting_picks_over_gadgets_when_it_melts():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(2, 4)
	_bench_with(session, [Vector2i(3, 8), Vector2i(5, 19)])
	var bench := session.workbench()
	DemoBot.new(session).step()
	var picked := bench.picked(0)
	assert_not_null(picked)
	var tray := bench.tray(0)
	var has_lasting := tray.any(func(card: RewardCard) -> bool: return card.kind != RewardCard.Kind.GADGET)
	assert_true(has_lasting, "a better tray always holds a lasting option")
	assert_ne(picked.kind, RewardCard.Kind.GADGET)


func test_the_bot_continues_after_a_blackout():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(3, 99)
	session.resolver().blacked_out = true
	session.finish_dive_if_over()
	assert_eq(session.screen, GameSession.SCREEN_INTERMISSION)
	assert_eq(DemoBot.new(session).step(), "continue")
	assert_eq(session.screen, GameSession.SCREEN_DIVING)


func test_the_bot_stops_at_the_result_screen():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(1, 99)
	session.resolver().blacked_out = true
	session.finish_dive_if_over()
	assert_eq(session.screen, GameSession.SCREEN_RESULT)
	assert_eq(DemoBot.new(session).step(), DemoBot.DONE)


func test_the_bot_defaults_are_the_careful_player_the_quotas_were_calibrated_against():
	var bot := DemoBot.new(GameSession.new(1))
	assert_eq([bot.depth_cap_base, bot.depth_cap_step], [6, 0])
	assert_eq(bot.return_margin, DemoBot.RETURN_MARGIN)
