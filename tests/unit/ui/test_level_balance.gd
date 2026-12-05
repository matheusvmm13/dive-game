extends GutTest

## The reference bots (GDD section 10.3) as a yardstick for the stratum quotas (section 10.2). The full
## sweep that sets the quotas is scripts/balance_sweep.gd; its report is kept in
## docs/evidence/M6/sweep-5-slot.txt. These are small deterministic samples that guard the shape.

const Sweep := preload("res://scripts/balance_sweep.gd")
const FIRST_DIVE_SEEDS := 12
const SWEEP_REPORT := "res://docs/evidence/M6/sweep-5-slot.txt"
## GDD 10.2 accepted bands, stratum 1 to 5 (percent).
const BANDS := [[90, 100], [70, 80], [60, 70], [50, 60], [40, 50]]


func _first_dive_haul(seed_value: int, stratum: int, reckless: bool) -> int:
	var session := GameSession.new(seed_value)
	session.start_stratum(seed_value, stratum)
	var bot := DemoBot.new(session)
	if reckless:
		bot.depth_cap_base = 5
		bot.depth_cap_step = 3
	var steps := 0
	while session.last_dive == null and steps < Sweep.MAX_STEPS:
		if bot.step() == DemoBot.STUCK:
			break
		steps += 1
	return session.last_dive.points_hauled if session.last_dive != null else 0


func test_req_run_010_no_stratum_won_on_dive_one():
	for stratum in range(1, 6):
		var quota := Strata.at(stratum).quota
		for reckless in [false, true]:
			var best := 0
			for seed_value in FIRST_DIVE_SEEDS:
				best = maxi(best, _first_dive_haul(seed_value, stratum, reckless))
			assert_lt(best, quota, "stratum %d, %s bot" % [stratum, "reckless" if reckless else "careful"])


func test_the_smallest_quota_is_above_the_richest_first_dive_the_chunk_pool_model_finds():
	assert_gt(Strata.quotas().min(), StratumConfig.BEST_MODELED_DIVE)


func test_req_run_009_careful_bot_win_rate_inside_band():
	var report := FileAccess.get_file_as_string(SWEEP_REPORT)
	assert_ne(report, "", "the 5-slot sweep report is committed")
	var found := 0
	for line in report.split("\n"):
		var parsed := RegEx.create_from_string("^stratum (\\d): ").search(line)
		if parsed == null:
			continue
		var stratum := int(parsed.get_string(1))
		var band: Array = BANDS[stratum - 1]
		var rate := Sweep.win_rate_of(line)
		assert_between(rate, band[0], band[1], "stratum %d" % stratum)
		var quota := RegEx.create_from_string("quota (\\d+):").search(line)
		assert_eq(int(quota.get_string(1)), Strata.at(stratum).quota, "the report was made with the quota in the stratum file (stratum %d)" % stratum)
		found += 1
	assert_eq(found, 5)


func test_a_stratum_is_only_won_after_the_second_dive():
	for stratum in range(1, 6):
		for seed_value in 4:
			var row: Dictionary = Sweep.play(seed_value, stratum, {})
			assert_false(row.stuck, "stratum %d seed %d" % [stratum, seed_value])
			assert_lte(row.dives_used, Strata.at(stratum).dives)
			if row.won:
				assert_gte(row.dives_used, 2, "stratum %d seed %d" % [stratum, seed_value])


func test_the_gentlest_stratum_asks_for_less_than_the_last():
	assert_lte(Strata.at(1).quota, Strata.at(5).quota)
