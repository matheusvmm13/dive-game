extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _texts(chips: Array[PreviewSummary.Chip]) -> Array:
	return chips.map(func(c: PreviewSummary.Chip) -> String: return c.text)


func _tones(chips: Array[PreviewSummary.Chip]) -> Array:
	return chips.map(func(c: PreviewSummary.Chip) -> int: return c.tone)


func _chips_for(dive: TurnResolver, action: TurnAction) -> Array[PreviewSummary.Chip]:
	return PreviewSummary.chips(dive, TurnMachine.simulate(dive, action), action)


func test_a_move_shows_depth_and_the_air_after_the_next_drain():
	var dive := Factory.dive("..........", 0)
	var chips := _chips_for(dive, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_eq(_texts(chips), ["DEPTH 0>3", "DRAIN -1", "O2 24>23"])


func test_a_refused_play_says_why():
	var dive := Factory.dive("..........", 0)
	var chips := _chips_for(dive, TurnAction.salvage(3, 0, true))
	assert_eq(chips.size(), 1)
	assert_eq(chips[0].tone, PreviewSummary.BAD)
	assert_eq(chips[0].text, DisplayNames.reason(TurnReport.REASON_CARD).to_upper())


func test_picking_up_a_relic_shows_the_relic_and_the_bigger_drain():
	var dive := Factory.dive("..2....", 3)
	var chips := _chips_for(dive, TurnAction.salvage(3, 0, true))
	assert_true(_texts(chips).has("RELIC +1"))
	assert_true(_texts(chips).has("O2 24>22"))


func test_dropping_a_relic_shows_it_leaving_and_the_air_it_buys():
	var dive := Factory.dive("....", 2)
	dive.o2 = 10
	dive.set_carried(Factory.loot(1))
	var chips := _chips_for(dive, TurnAction.salvage(3, 0, false, 0))
	assert_true(_texts(chips).has("RELIC -1"))
	assert_true(_texts(chips).has("O2 10>12"))


func test_breathing_shows_the_gain_and_the_drain_apart_from_the_net_air():
	var dive := Factory.dive("....", 2)
	dive.o2 = 10
	var chips := _chips_for(dive, TurnAction.rebreather(2, 0))
	assert_eq(_texts(chips), ["BREATHE +2", "DRAIN -1", "O2 10>11"])
	assert_eq(chips[0].tone, PreviewSummary.GOOD)
	assert_eq(chips[1].tone, PreviewSummary.BAD)


func test_breathing_that_the_drain_cancels_does_not_read_as_nothing():
	var dive := Factory.dive("....", 1)
	dive.conveyor.slots = ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
	dive.o2 = 10
	var chips := _chips_for(dive, TurnAction.rebreather(1, 0))
	assert_eq(_texts(chips), ["BREATHE +1", "DRAIN -1", "O2 10>10"])


func test_breathing_is_capped_at_max_air_in_the_gain_chip():
	var dive := Factory.dive("....", 2)
	dive.o2 = dive.max_o2() - 1
	var chips := _chips_for(dive, TurnAction.rebreather(2, 0))
	assert_eq(_texts(chips)[0], "BREATHE +1")


func test_every_turn_shows_the_drain_before_the_air():
	var dive := Factory.dive("..2....", 3)
	var texts := _texts(_chips_for(dive, TurnAction.salvage(3, 0, true)))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("DRAIN")))
	assert_false(texts.any(func(t: String) -> bool: return t.begins_with("BREATHE")))


func test_a_flush_shows_the_battery():
	var dive := Factory.dive("....", 2)
	assert_true(_texts(_chips_for(dive, TurnAction.flush(5))).has("POWER CELL +1"))


func test_spending_batteries_shows_them_leaving():
	var dive := Factory.dive("..........", 0)
	dive.conveyor.power_cells = 2
	var chips := _chips_for(dive, TurnAction.propellers(5, 2, Direction.DOWN, 7))
	assert_true(_texts(chips).has("POWER CELL -2"))


func test_sonar_shows_how_many_tiles_it_reveals():
	var dive := Factory.dive("1.2.3....", 0)
	assert_true(_texts(_chips_for(dive, TurnAction.sonar(4, 0))).has("REVEAL 3"))


func test_a_current_push_is_shown_in_tiles():
	var dive := Factory.dive("..>.....", 0)
	var chips := _chips_for(dive, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_true(_texts(chips).has("CURRENT +1"))


func test_surfacing_and_blackout_lead_the_summary_with_a_clear_outcome():
	var home := Factory.dive("..........", 2)
	var surface := _chips_for(home, TurnAction.propellers(5, 0, Direction.UP, 3))
	assert_eq(surface[0].text, "SURFACE")
	assert_eq(surface[0].tone, PreviewSummary.GOOD)
	var doomed := Factory.dive("..........", 2)
	doomed.o2 = 2
	doomed.set_carried(Factory.loot(2))
	var blackout := _chips_for(doomed, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(blackout[0].text, "BLACKOUT")
	assert_eq(blackout[0].tone, PreviewSummary.BAD)


func test_air_is_toned_by_how_much_is_left():
	var safe := _chips_for(Factory.dive("..........", 0), TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(safe[2].tone, PreviewSummary.GOOD)
	var thin := Factory.dive("..........", 0)
	thin.o2 = 5
	var low := _chips_for(thin, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(low[2].tone, PreviewSummary.WARN)


func test_a_summary_never_has_more_than_the_max_chips():
	var dive := Factory.dive("..>.2....", 0)
	dive.conveyor.power_cells = 2
	var chips := _chips_for(dive, TurnAction.propellers(5, 2, Direction.DOWN, 3))
	assert_lte(chips.size(), PreviewSummary.MAX_CHIPS)


func test_chips_are_plain_ascii():
	var dive := Factory.dive("..2....", 3)
	for chip in _chips_for(dive, TurnAction.salvage(3, 0, true)):
		for i in chip.text.length():
			assert_lt(chip.text.unicode_at(i), 128)


func test_when_everything_happens_at_once_the_most_important_chips_win():
	var before := Factory.dive("..........", 0)
	var after := Factory.dive("..........", 0)
	after.set_carried(Factory.loot(1))
	var report := TurnReport.new()
	report.after = after
	report.depth = 3
	report.o2 = 20
	report.power_cells = before.conveyor.power_cells + 1
	report.revealed_count = 3
	report.pushed_by_current = 2
	report.tool_draws.append(Vector2i(1, 1))
	var chips := PreviewSummary.chips(before, report)
	assert_eq(_texts(chips), ["DEPTH 0>3", "O2 24>20", "RELIC +1", "POWER CELL +1", "REVEAL 3"])


func test_a_cycle_flush_says_it_only_cycles_and_earns_no_battery():
	var dive := Factory.dive("....", 2)
	var action := TurnAction.flush(4)
	var chips := PreviewSummary.chips(dive, TurnMachine.simulate(dive, action), action)
	assert_true(_texts(chips).has("CYCLE"))
	assert_false(_texts(chips).has("POWER CELL +1"))


func test_the_slot_five_flush_shows_the_battery_and_no_cycle_chip():
	var dive := Factory.dive("....", 2)
	var action := TurnAction.flush(5)
	var chips := PreviewSummary.chips(dive, TurnMachine.simulate(dive, action), action)
	assert_true(_texts(chips).has("POWER CELL +1"))
	assert_false(_texts(chips).has("CYCLE"))


func test_a_battery_flush_at_the_cap_says_the_battery_is_wasted():
	var dive := Factory.dive("....", 2)
	dive.conveyor.power_cells = 3
	var action := TurnAction.flush(5)
	var chips := PreviewSummary.chips(dive, TurnMachine.simulate(dive, action), action)
	assert_true(_texts(chips).has("POWER CELLS FULL"))
