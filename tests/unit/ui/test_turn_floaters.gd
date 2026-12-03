extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _play(dive: TurnResolver, action: TurnAction) -> Array[TurnFloaters.Floater]:
	var o2 := dive.o2
	var relics := dive.carried.size()
	var report := TurnMachine.execute(dive, action)
	return TurnFloaters.for_turn(report, o2, relics)


func _texts(found: Array[TurnFloaters.Floater]) -> Array:
	return found.map(func(f: TurnFloaters.Floater) -> String: return f.text)


func test_every_turn_floats_the_air_it_cost():
	var found := _play(Factory.dive("..........", 0), TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_eq(_texts(found), ["O2 -1"])
	assert_eq(found[0].tone, PreviewSummary.BAD)
	assert_eq(found[0].anchor, TurnFloaters.AIR)


func test_breathing_floats_the_air_gained():
	var dive := Factory.dive("....", 2)
	dive.o2 = 10
	var found := _play(dive, TurnAction.rebreather(2, 0))
	assert_eq(_texts(found), ["O2 +2", "O2 -1"], "+2 breathed, then -1 drained: both shown")
	assert_eq(found[0].tone, PreviewSummary.GOOD)
	assert_eq(found[1].tone, PreviewSummary.BAD)
	assert_eq(found[0].anchor, TurnFloaters.AIR)
	assert_eq(found[1].anchor, TurnFloaters.AIR)


func test_breathing_that_the_drain_cancels_still_floats_the_gain_and_the_cost():
	var dive := Factory.dive("....", 1)
	dive.conveyor.slots = ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
	dive.o2 = 10
	var found := _play(dive, TurnAction.rebreather(1, 0))
	assert_eq(dive.o2, 10, "slot 1 breathes +1, the drain takes 1")
	assert_eq(_texts(found), ["O2 +1", "O2 -1"])


func test_breathing_with_relics_floats_the_bigger_drain():
	var dive := Factory.dive("....", 2)
	dive.o2 = 10
	dive.set_carried(Factory.loot(2))
	var found := _play(dive, TurnAction.rebreather(2, 0))
	assert_eq(_texts(found), ["O2 +2", "O2 -3"])


func test_breathing_at_full_air_floats_only_the_drain():
	var dive := Factory.dive("....", 2)
	dive.o2 = dive.max_o2()
	var found := _play(dive, TurnAction.rebreather(2, 0))
	assert_eq(_texts(found), ["O2 -1"])


func test_picking_up_a_relic_floats_it_at_the_diver_as_well():
	var found := _play(Factory.dive("..2....", 3), TurnAction.salvage(3, 0, true))
	assert_eq(_texts(found), ["O2 -2", "+1 RELIC"])
	assert_eq(found[1].anchor, TurnFloaters.DIVER)


func test_dropping_a_relic_floats_it_leaving():
	var dive := Factory.dive("....", 2)
	dive.set_carried(Factory.loot(1))
	var found := _play(dive, TurnAction.salvage(3, 0, false, 0))
	assert_true(_texts(found).has("-1 RELIC"))


func test_surfacing_floats_nothing_because_the_screen_changes():
	var found := _play(Factory.dive("..........", 2), TurnAction.propellers(5, 0, Direction.UP, 3))
	assert_eq(found.size(), 0)


func test_a_refused_turn_floats_nothing():
	var dive := Factory.dive("..........", 0)
	assert_eq(_play(dive, TurnAction.salvage(3, 0, true)).size(), 0)


func test_the_planner_remembers_the_air_and_relics_from_before_the_commit():
	var planner := TurnPlanner.new(Factory.dive("..2....", 3))
	planner.tap_card(3)
	planner.confirm()
	assert_eq(planner.last_o2_before, 24)
	assert_eq(planner.last_relics_before, 0)


func test_surfacing_by_winch_floats_no_air_cost_because_the_screen_changes():
	var dive := Factory.dive("..........", 1)
	var found := _play(dive, TurnAction.tow_cable(1, 0, 1))
	assert_true(dive.extracted)
	assert_lt(dive.o2, 24, "the winch cost oxygen")
	assert_eq(found.size(), 0)
