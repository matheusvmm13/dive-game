extends GutTest

## The bot plays through the same session/planner calls a player's taps reach,
## so a complete level here proves the whole flow (previews, destinations, reward
## drafts, gadget offers, dives, result) works end to end.

const SEEDS := [1, 2, 3, 4, 5, 6]
const MAX_STEPS := 900


func _play(seed_value: int) -> Dictionary:
	var session := GameSession.new(seed_value)
	var bot := DemoBot.new(session)
	var steps := 0
	var drafts := 0
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		var before := session.screen
		var label := bot.step()
		assert_ne(label, DemoBot.STUCK, "seed %d step %d" % [seed_value, steps])
		if label == DemoBot.STUCK:
			break
		if before == GameSession.SCREEN_DIVING and session.screen == GameSession.SCREEN_INTERMISSION and session.has_draft():
			drafts += 1
		steps += 1
	return {"session": session, "steps": steps, "drafts": drafts}


func test_the_bot_finishes_a_level_on_every_seed():
	for seed_value in SEEDS:
		var result := _play(seed_value)
		var session: GameSession = result.session
		assert_eq(session.screen, GameSession.SCREEN_RESULT, "seed %d reached the result screen" % seed_value)
		assert_true(result.steps < MAX_STEPS, "seed %d did not loop forever" % seed_value)
		assert_true(session.run.state.dive_number <= session.run.state.level.dives)


func test_the_bot_scores_points_and_takes_rewards_somewhere():
	var points := 0
	var drafts := 0
	for seed_value in SEEDS:
		var result := _play(seed_value)
		points += result.session.run.state.research_points
		drafts += result.drafts
	assert_gt(points, 0)
	assert_gt(drafts, 0)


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


func test_the_bot_prefers_permanent_rewards_over_gadgets():
	var session := GameSession.new(2)
	session.run.state.level = LevelConfig.new(4, 99)
	session.resolver().extracted = true
	session.finish_dive_if_over()
	session.run.draft = [RewardCard.gadget(Gadgets.REVERSE_GEAR), RewardCard.suit_o2(), RewardCard.upgrade(ConveyorState.ID_SONAR)] as Array[RewardCard]
	DemoBot.new(session).step()
	assert_eq(session.run.state.level_of(ConveyorState.ID_SONAR), 2)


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
