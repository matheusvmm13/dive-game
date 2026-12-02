extends GutTest

## The end-of-level screen: quota met, quota failed, or a blackout that ended the run.


func _lost_by_blackout(carried: Array[Treasure] = []) -> GameSession:
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(1, 50)
	s.resolver().set_carried(carried)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	return s


func _lost_short_of_quota() -> GameSession:
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(1, 50)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(0)
	s.confirm_workbench()
	return s


func _won() -> GameSession:
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(3, 5)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 9)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.bank_relic(0)
	s.confirm_workbench()
	return s


func test_a_blackout_on_the_last_dive_is_an_end_of_run_screen():
	var s := _lost_by_blackout([Treasure.of_dots(3, 8), Treasure.of_dots(1, 2)] as Array[Treasure])
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	var model := ResultModel.from(s)
	assert_eq(model.kind, ResultModel.Kind.BLACKOUT)
	assert_eq(model.title, "BLACKOUT")
	assert_false(model.good)
	assert_string_contains(model.subtitle, "RUIN STACK")
	assert_eq(model.lines[0], "10 PTS LOST IN THE RUIN STACK")


func test_an_unmet_quota_after_a_safe_surface_is_quota_failed():
	var s := _lost_short_of_quota()
	var model := ResultModel.from(s)
	assert_eq(model.kind, ResultModel.Kind.QUOTA_FAILED)
	assert_eq(model.title, "QUOTA FAILED")
	assert_eq(model.progress, "5 / 50")


func test_meeting_the_quota_is_a_win_with_one_button():
	var s := _won()
	assert_eq(s.screen, GameSession.SCREEN_RESULT)
	var model := ResultModel.from(s)
	assert_eq(model.kind, ResultModel.Kind.WON)
	assert_eq(model.title, "QUOTA MET")
	assert_true(model.good)
	assert_eq(model.buttons.size(), 1)
	assert_eq(model.buttons[0].action, ResultModel.Action.NEXT)
	assert_eq(model.buttons[0].label, "NEW LEVEL >>")


func test_req_run_004_lost_stratum_ends_run_without_retry():
	var s := GameSession.new(3)
	s.run.state.stratum_index = 2
	s.run.state.level = StratumConfig.new(1, 50)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_true(s.run.run_over)
	assert_false(s.run.run_won)
	var model := ResultModel.from(s)
	assert_eq(model.buttons.size(), 1)
	assert_eq(model.buttons[0].action, ResultModel.Action.NEXT)
	assert_ne(model.buttons[0].label, "RETRY LEVEL")
	for button in model.buttons:
		assert_ne(button.action, ResultModel.Action.RETRY)


func test_a_lost_lesson_offers_only_retry_lesson():
	var s := GameSession.new(3)
	s.start_tutorial(2)
	s.run.state.level = StratumConfig.new(1, 50)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	var model := ResultModel.from(s)
	assert_eq(model.buttons.size(), 1)
	assert_eq(model.buttons[0].action, ResultModel.Action.NEXT)
	assert_eq(model.buttons[0].label, "RETRY LESSON >>")


func test_the_haul_lines_summarise_the_level():
	var s := _lost_short_of_quota()
	var model := ResultModel.from(s)
	assert_true(model.lines.has("1 OF 1 DIVES USED"))
	assert_true(model.lines.has("5 PTS BANKED"))
	assert_true(model.lines.has("0 RELICS MELTED"))


func test_melted_relics_are_counted_in_the_haul():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(2, 50)
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(2, 4)]
	s.resolver().set_carried(loot)
	s.resolver().extracted = true
	s.finish_dive_if_over()
	s.melt_relic(0)
	s.pick_melt(0, 0)
	s.melt_relic(1)
	s.pick_melt(1, 1)
	s.confirm_workbench()
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	var model := ResultModel.from(s)
	assert_true(model.lines.has("2 RELICS MELTED"))


func test_the_retry_button_restarts_the_same_level():
	var s := _lost_by_blackout()
	s.retry_level()
	assert_eq([s.seed_value, s.level_index, s.screen, s.run.state.archive_points], [3, 0, GameSession.SCREEN_DIVING, 0])


func test_retrying_a_lesson_restarts_that_lesson():
	var s := GameSession.new(3)
	s.start_tutorial(3)
	s.retry_level()
	assert_eq(s.tutorial_level, 3)


func test_a_mid_level_blackout_is_not_an_end_screen():
	var s := GameSession.new(3)
	s.run.state.level = StratumConfig.new(3, 50)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	assert_eq(s.screen, GameSession.SCREEN_INTERMISSION)
