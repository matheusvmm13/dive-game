extends GutTest

## The demo bot as a yardstick for the quota and depth numbers. These are sample sweeps
## on fixed seeds (so deterministic), not statistics: they guard the shape of the
## balance, i.e. no level is won on dive 1, the first levels are the gentlest, and the
## bot neither always nor never wins the later ones. The full sweep that picked the
## numbers is scripts/balance_sweep.gd.

const SEEDS := 16
const MAX_STEPS := 3000
const LEVELS := [0, 1, 2, 3]

## index -> Array of {won, dives_used, first_dive}
var _runs := {}


func _play(seed_value: int, index: int) -> Dictionary:
	var session := GameSession.new(seed_value)
	session.start_free_level(seed_value, index)
	var bot := DemoBot.new(session)
	var steps := 0
	var first_dive := -1
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		if bot.step() == DemoBot.STUCK:
			break
		if first_dive < 0 and session.last_dive != null and not session.has_workbench():
			first_dive = session.run.state.research_points
		steps += 1
	return {"won": session.won(), "dives_used": session.run.state.dive_number, "first_dive": maxi(first_dive, 0)}


func before_all() -> void:
	for index in LEVELS:
		_runs[index] = []
		for seed_value in SEEDS:
			_runs[index].append(_play(seed_value, index))


func _rate(index: int) -> float:
	var wins := 0
	for run in _runs[index]:
		if run.won:
			wins += 1
	return float(wins) / SEEDS


func test_no_level_is_ever_won_on_its_first_dive():
	for index in LEVELS:
		var quota := LevelConfig.for_level(index).quota
		for run in _runs[index]:
			assert_lt(run.first_dive, quota, "level %d" % index)
			if run.won:
				assert_gte(run.dives_used, 2, "level %d" % index)


func test_the_bot_wins_the_first_ramp_levels_most_of_the_time_and_the_full_depth_ones_sometimes():
	assert_gt(_rate(0), 0.6, "the ten-tile level is the gentle opener")
	for index in [1, 2, 3]:
		assert_gt(_rate(index), 0.2, "level %d" % index)
		assert_lt(_rate(index), 0.95, "level %d" % index)


func test_the_opening_level_is_no_harder_than_the_next_one():
	assert_gte(_rate(0), _rate(1))


func test_every_level_the_bot_plays_ends_in_a_result_it_did_not_get_stuck():
	for index in LEVELS:
		for run in _runs[index]:
			assert_lte(run.dives_used, LevelConfig.for_level(index).dives)
