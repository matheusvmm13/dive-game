extends GutTest

## The stratum result and run end models are built from the session, not by the screens.


func before_each() -> void:
	Run.start_seed(7)


func test_a_missing_session_gives_empty_models() -> void:
	var result := StratumResultModel.from(null)
	assert_eq(result.kind, StratumResultModel.Kind.EMPTY)
	assert_eq(result.headline, "")
	var run_end := RunEndModel.from_session(null, 2)
	assert_eq(run_end.headline, "Run over")
	assert_eq(run_end.picks_unspent, 2)


func test_a_dive_over_result_lists_ap_dives_and_the_ledger() -> void:
	var result := StratumResultModel.from(Run.demo_session())
	assert_eq(result.kind, StratumResultModel.Kind.DIVE_OVER)
	assert_eq(result.headline, "Dive over")
	assert_eq(result.action_text, "Continue")
	assert_not_null(result.ledger)
	assert_eq(result.stats.size(), 2)
	assert_eq(result.stats[0][0], "Archive Points")
	assert_eq(result.stats[1][0], "Dives used")
	assert_eq(result.next_depth, "")


func test_the_run_end_reads_the_seed_stratum_and_points() -> void:
	var model := RunEndModel.from_session(Run.demo_session(), 1)
	assert_eq(model.seed_text, "Seed 7")
	assert_eq(model.picks_unspent, 1)
	assert_true(model.stratum_line.begins_with("Reached "))
	assert_true(model.points_line.ends_with("Archive Points"))
