extends GutTest

const NONE := PreviewHighlights.NONE
const SAFE := PreviewHighlights.SAFE
const DANGER := PreviewHighlights.DANGER
const FATAL := PreviewHighlights.FATAL


func _report(o2: int, outcome: String = TurnResolver.OUTCOME_OK, drain: int = 1) -> TurnReport:
	var report := TurnReport.new()
	report.o2 = o2
	report.o2_drain = drain
	report.outcome = outcome
	return report


func test_cyan_when_at_least_six_oxygen_remains():
	assert_eq(PreviewHighlights.classify(_report(25)), SAFE)
	assert_eq(PreviewHighlights.classify(_report(6)), SAFE)


func test_amber_between_one_and_five_oxygen():
	assert_eq(PreviewHighlights.classify(_report(5)), DANGER)
	assert_eq(PreviewHighlights.classify(_report(1)), DANGER)


func test_red_when_the_turn_ends_at_zero_or_blacks_out():
	assert_eq(PreviewHighlights.classify(_report(0)), FATAL)
	assert_eq(PreviewHighlights.classify(_report(0, TurnResolver.OUTCOME_BLACKOUT)), FATAL)
	assert_eq(PreviewHighlights.classify(_report(3, TurnResolver.OUTCOME_BLACKOUT)), FATAL)


func test_reaching_the_submarine_is_always_safe():
	assert_eq(PreviewHighlights.classify(_report(1, TurnResolver.OUTCOME_EXTRACTED, 0)), SAFE)


func test_a_refused_play_is_not_highlighted():
	assert_eq(PreviewHighlights.classify(TurnReport.illegal(TurnReport.REASON_CARD, null)), NONE)


func test_each_highlight_has_its_own_fill_and_none_is_transparent():
	assert_eq(PreviewHighlights.fill(NONE).a, 0.0)
	var fills := [PreviewHighlights.fill(SAFE), PreviewHighlights.fill(DANGER), PreviewHighlights.fill(FATAL)]
	assert_ne(fills[0], fills[1])
	assert_ne(fills[1], fills[2])
	assert_true(fills[0].b > fills[0].r, "safe is cyan")
	assert_true(fills[1].r > fills[1].b, "danger is amber")
	assert_true(fills[2].r > fills[2].g and fills[2].r > fills[2].b, "fatal is red")


func test_the_oxygen_bar_splits_into_solid_and_a_drain_segment():
	var bar := O2BarModel.from(18, 25, _report(15, TurnResolver.OUTCOME_OK, 3))
	assert_eq([bar.current, bar.after, bar.max_o2, bar.drain, bar.fatal], [18, 15, 25, 3, false])


func test_the_bar_turns_red_when_the_play_is_fatal_and_never_goes_below_zero():
	var bar := O2BarModel.from(2, 25, _report(0, TurnResolver.OUTCOME_BLACKOUT, 3))
	assert_true(bar.fatal)
	assert_eq(bar.after, 0)


func test_an_extraction_or_refused_play_shows_no_drain_segment():
	var home := O2BarModel.from(4, 25, _report(4, TurnResolver.OUTCOME_EXTRACTED, 0))
	assert_eq(home.after, 4)
	var refused := O2BarModel.from(4, 25, TurnReport.illegal(TurnReport.REASON_CARD, null))
	assert_eq(refused.after, 4)
	assert_false(refused.fatal)


func test_oxygen_alert_levels():
	assert_eq(OxygenAlert.level(25), OxygenAlert.NORMAL)
	assert_eq(OxygenAlert.level(9), OxygenAlert.NORMAL)
	assert_eq(OxygenAlert.level(8), OxygenAlert.LOW)
	assert_eq(OxygenAlert.level(6), OxygenAlert.LOW)
	assert_eq(OxygenAlert.level(5), OxygenAlert.CRITICAL)
	assert_eq(OxygenAlert.level(1), OxygenAlert.CRITICAL)


func test_the_crimson_vignette_starts_at_five_and_deepens():
	assert_eq(OxygenAlert.vignette(6), 0.0)
	assert_almost_eq(OxygenAlert.vignette(5), 0.2, 0.001)
	assert_almost_eq(OxygenAlert.vignette(1), 1.0, 0.001)
	assert_almost_eq(OxygenAlert.vignette(0), 1.0, 0.001)
	assert_true(OxygenAlert.vignette(3) > OxygenAlert.vignette(4))


func test_the_heartbeat_runs_only_while_critical_and_alive():
	assert_false(OxygenAlert.heartbeat(6))
	assert_true(OxygenAlert.heartbeat(5))
	assert_true(OxygenAlert.heartbeat(1))
	assert_false(OxygenAlert.heartbeat(0))
