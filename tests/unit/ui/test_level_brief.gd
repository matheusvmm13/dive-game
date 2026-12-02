extends GutTest

## The nautical order slip shown before dive one: DEPTH, DIVES and QUOTA, gone after
## about a second or on a tap, sliding up into the gauge as it leaves.


func _brief(enabled: bool = true) -> LevelBrief:
	var brief := LevelBrief.new()
	brief.enabled = enabled
	brief.show_for(10, StratumConfig.new(3, 27))
	return brief


func test_it_shows_the_depth_dives_and_quota_of_the_level():
	var brief := _brief()
	assert_true(brief.visible)
	assert_eq([brief.depth, brief.dives, brief.quota], [10, 3, 27])
	assert_eq(brief.slide(), 0.0)
	assert_true(brief.blocks_input())


func test_it_dismisses_itself_after_about_a_second():
	var brief := _brief()
	brief.tick(LevelBrief.READ_TIME - 0.05)
	assert_true(brief.visible)
	assert_eq(brief.slide(), 0.0)
	brief.tick(0.1)
	assert_gt(brief.slide(), 0.0, "it starts yielding to the gauge")
	brief.tick(LevelBrief.SLIDE_TIME)
	assert_false(brief.visible)
	assert_false(brief.blocks_input())


func test_the_slide_runs_from_nothing_to_one_over_its_own_time():
	var brief := _brief()
	brief.tick(LevelBrief.READ_TIME)
	assert_eq(brief.slide(), 0.0)
	brief.tick(LevelBrief.SLIDE_TIME / 2.0)
	assert_almost_eq(brief.slide(), 0.5, 0.01)


func test_a_tap_anywhere_starts_the_slide_at_once_and_is_consumed():
	var brief := _brief()
	assert_true(brief.tap())
	assert_true(brief.visible, "it still slides out")
	brief.tick(0.05)
	assert_gt(brief.slide(), 0.0)
	brief.tick(LevelBrief.SLIDE_TIME)
	assert_false(brief.visible)


func test_taps_during_the_slide_are_still_consumed_but_do_not_restart_it():
	var brief := _brief()
	brief.tap()
	brief.tick(LevelBrief.SLIDE_TIME / 2.0)
	var half := brief.slide()
	assert_true(brief.tap())
	assert_almost_eq(brief.slide(), half, 0.001)


func test_a_tap_when_nothing_shows_is_not_consumed():
	var brief := _brief()
	brief.dismiss()
	assert_false(brief.tap())
	assert_false(brief.visible)


func test_dismiss_closes_it_immediately():
	var brief := _brief()
	brief.dismiss()
	assert_false(brief.visible)
	assert_false(brief.blocks_input())


func test_a_disabled_brief_never_shows():
	var brief := _brief(false)
	assert_false(brief.visible)
	brief.show_for(10, StratumConfig.new(3, 27))
	assert_false(brief.visible)


func test_showing_again_restarts_the_clock():
	var brief := _brief()
	brief.tick(LevelBrief.READ_TIME + LevelBrief.SLIDE_TIME)
	assert_false(brief.visible)
	brief.show_for(14, StratumConfig.new(4, 44))
	assert_true(brief.visible)
	assert_eq([brief.depth, brief.dives, brief.quota, brief.slide()], [14, 4, 44, 0.0])


func test_ticks_while_hidden_do_nothing():
	var brief := _brief()
	brief.dismiss()
	brief.tick(5.0)
	assert_false(brief.visible)


# --- as the session uses it ------------------------------------------------------------------

func test_a_new_level_opens_its_brief():
	var s := GameSession.new(3)
	assert_true(s.brief.visible)
	assert_eq([s.brief.depth, s.brief.dives, s.brief.quota], [s.run.trench.length(), s.run.state.level.dives, s.run.state.level.quota])


func test_a_lesson_gets_its_brief_too():
	var s := GameSession.new(3)
	s.brief.dismiss()
	s.start_tutorial(2)
	assert_true(s.brief.visible)
	assert_eq(s.brief.quota, TutorialCampaign.level(2).quota)


func test_a_session_with_briefs_off_shows_none():
	var s := GameSession.new(3)
	s.brief.enabled = false
	s.brief.dismiss()
	s.restart(4)
	assert_false(s.brief.visible)


func test_later_dives_of_the_same_level_show_no_brief():
	var s := GameSession.new(3)
	s.brief.dismiss()
	s.run.state.level = StratumConfig.new(3, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	s.continue_from_intermission()
	assert_false(s.brief.visible)


func test_retrying_a_level_shows_the_brief_again():
	var s := GameSession.new(3)
	s.brief.dismiss()
	s.run.state.level = StratumConfig.new(1, 99)
	s.resolver().blacked_out = true
	s.finish_dive_if_over()
	s.retry_level()
	assert_true(s.brief.visible)
