extends GutTest

## The bot plays through the same session/planner calls a player's taps reach,
## so a complete run here proves the whole flow (previews, destinations, shop,
## gadget offers, three dives, result) works end to end.

const SEEDS := [1, 2, 3, 4, 5, 6]
const MAX_STEPS := 600


func _play(seed_value: int) -> Dictionary:
	var session := GameSession.new(seed_value)
	var bot := DemoBot.new(session)
	var steps := 0
	var outcomes := []
	var seen_shop := false
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		var before := session.screen
		var label := bot.step()
		assert_ne(label, DemoBot.STUCK, "seed %d step %d" % [seed_value, steps])
		if label == DemoBot.STUCK:
			break
		if before == GameSession.SCREEN_DIVING and session.screen == GameSession.SCREEN_SHOP:
			seen_shop = true
		if session.last_dive != null and (outcomes.is_empty() or outcomes[-1] != session.last_dive):
			outcomes.append(session.last_dive)
		steps += 1
	return {"session": session, "steps": steps, "shop": seen_shop, "outcomes": outcomes}


func test_the_bot_finishes_a_three_dive_run_on_every_seed():
	for seed_value in SEEDS:
		var result := _play(seed_value)
		var session: GameSession = result.session
		assert_eq(session.screen, GameSession.SCREEN_RESULT, "seed %d reached the result screen" % seed_value)
		assert_eq(session.run.state.dive_number, RunState.DIVES_PER_RUN)
		assert_true(result.steps < MAX_STEPS, "seed %d did not loop forever" % seed_value)
		assert_true(result.shop, "seed %d visited the shop" % seed_value)


func test_the_bot_actually_scores_points_and_uses_the_shop_somewhere():
	var total_points := 0
	var upgrades := 0
	var gear := 0
	for seed_value in SEEDS:
		var session: GameSession = _play(seed_value).session
		total_points += session.run.state.banked_points
		upgrades += session.run.state.upgraded_card_count()
		gear += session.run.state.gear.size()
	assert_true(total_points > 0, "someone banked something (%d)" % total_points)
	assert_true(upgrades + gear > 0, "and spent it")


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


func test_the_bot_stops_at_the_result_screen():
	var session := GameSession.new(2)
	session.run.state.dive_number = 3
	session.resolver().resolve_arrival_at_sub()
	session.finish_dive_if_over()
	assert_eq(session.screen, GameSession.SCREEN_RESULT)
	assert_eq(DemoBot.new(session).step(), DemoBot.DONE)
