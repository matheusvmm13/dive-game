extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _dive(o2: int, carrying: int = 0) -> TurnResolver:
	var dive := Factory.dive("..........", 4)
	dive.o2 = o2
	dive.set_carried(Factory.loot(carrying))
	return dive


func test_a_comfortable_dive_has_no_warning():
	assert_eq(TurnaroundWarning.level(_dive(24)), TurnaroundWarning.NONE)
	assert_eq(TurnaroundWarning.level(_dive(13, 2)), TurnaroundWarning.NONE)


func test_half_oxygen_or_less_with_a_relic_says_head_home():
	assert_eq(TurnaroundWarning.level(_dive(12, 1)), TurnaroundWarning.LOW_AIR)
	assert_eq(TurnaroundWarning.level(_dive(8, 1)), TurnaroundWarning.LOW_AIR)


func test_the_half_way_mark_follows_the_suit_s_maximum():
	var dive := _dive(14, 1)
	dive.run.max_o2_bonus = 3
	assert_eq(dive.max_o2(), 28)
	assert_eq(TurnaroundWarning.level(dive), TurnaroundWarning.LOW_AIR)
	dive.o2 = 15
	assert_eq(TurnaroundWarning.level(dive), TurnaroundWarning.NONE)


func test_the_tutorial_threshold_is_the_same_half_way_mark():
	assert_eq(TutorialCoach.LOW_AIR_O2, RunState.BASE_MAX_O2 / 2)


func test_low_air_without_a_relic_is_not_a_turnaround_call():
	assert_eq(TurnaroundWarning.level(_dive(6, 0)), TurnaroundWarning.NONE)


func test_when_the_next_drain_would_take_all_the_air_it_warns_of_a_blackout():
	assert_eq(TurnaroundWarning.level(_dive(3, 2)), TurnaroundWarning.BLACKOUT_RISK, "drain is 3")
	assert_eq(TurnaroundWarning.level(_dive(4, 2)), TurnaroundWarning.LOW_AIR, "one air to spare")
	assert_eq(TurnaroundWarning.level(_dive(1, 0)), TurnaroundWarning.BLACKOUT_RISK)


func test_a_finished_dive_shows_no_warning():
	var dive := _dive(2, 1)
	dive.extracted = true
	assert_eq(TurnaroundWarning.level(dive), TurnaroundWarning.NONE)


func test_each_level_has_its_own_short_ascii_text():
	assert_eq(TurnaroundWarning.text(TurnaroundWarning.NONE), "")
	assert_ne(TurnaroundWarning.text(TurnaroundWarning.LOW_AIR), "")
	assert_ne(TurnaroundWarning.text(TurnaroundWarning.BLACKOUT_RISK), TurnaroundWarning.text(TurnaroundWarning.LOW_AIR))
	for level in [TurnaroundWarning.LOW_AIR, TurnaroundWarning.BLACKOUT_RISK]:
		assert_lte(TurnaroundWarning.text(level).length(), 30)


func test_the_submarine_pulses_for_either_warning():
	assert_false(TurnaroundWarning.pulses_submarine(TurnaroundWarning.NONE))
	assert_true(TurnaroundWarning.pulses_submarine(TurnaroundWarning.LOW_AIR))
	assert_true(TurnaroundWarning.pulses_submarine(TurnaroundWarning.BLACKOUT_RISK))


func test_the_hud_carries_the_warning():
	var session := GameSession.new(3)
	session.resolver().set_carried(Factory.loot(1))
	session.resolver().o2 = 10
	assert_eq(HudModel.from(session).warning, TurnaroundWarning.LOW_AIR)
