extends GutTest

## The demo bot as a yardstick for the quota numbers. These are sample sweeps on fixed
## seeds (so deterministic), not statistics: they guard the shape of the balance, i.e.
## no level is won on dive 1 and the bot neither always nor never wins. The full sweep
## that picked the numbers is scripts/balance_sweep.gd.

const SEEDS := 24
const MAX_STEPS := 3000


## What a bot banks, dive by dive, on a four-dive level with an unreachable quota.
func _cumulative(seed_value: int) -> Array[int]:
	var session := GameSession.new(seed_value)
	session.run.state.level = LevelConfig.new(4, 999999)
	var bot := DemoBot.new(session)
	var haul: Array[int] = []
	var last: GameSession.DiveSummary = null
	var steps := 0
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		if bot.step() == DemoBot.STUCK:
			break
		if session.last_dive != null and session.last_dive != last:
			last = session.last_dive
			haul.append(session.run.state.research_points)
		steps += 1
	return haul


var _sweep: Array = []


func before_all() -> void:
	for seed_value in SEEDS:
		_sweep.append(_cumulative(seed_value))


func _win_rate(dives: int) -> float:
	var quota := LevelConfig.quota_for_dives(dives)
	var wins := 0
	for haul in _sweep:
		if haul.size() >= dives and haul[dives - 1] >= quota:
			wins += 1
	return float(wins) / _sweep.size()


func test_no_level_is_won_on_the_first_dive():
	var quota := LevelConfig.quota_for_dives(LevelConfig.MIN_DIVES)
	for haul in _sweep:
		assert_lt(haul[0], quota)


func test_the_bot_wins_some_but_not_all_levels_at_every_dive_count():
	for dives in [2, 3, 4]:
		var rate := _win_rate(dives)
		assert_gt(rate, 0.2, "%d dives" % dives)
		assert_lt(rate, 0.95, "%d dives" % dives)


func test_the_bot_banks_more_with_every_extra_dive():
	var totals := [0, 0, 0]
	for haul in _sweep:
		for i in 3:
			if haul.size() > i + 1:
				totals[i] += haul[i + 1]
	assert_gt(totals[1], totals[0])
	assert_gt(totals[2], totals[1])
