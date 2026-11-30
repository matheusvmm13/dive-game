extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const PROPS := ConveyorState.ID_PROPELLERS


func _tiles(spec: String) -> Array[TrenchTile]:
	var lane: Array[TrenchTile] = []
	for tile in Factory.trench(spec).tiles:
		lane.append(tile)
	return lane


## Fork starting at depth 3: left ".." and right "23"; sand before and after.
func _dive() -> TurnResolver:
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add(TrenchTile.sand())
	g.add_fork(_tiles(".."), _tiles("23"))
	g.add(TrenchTile.sand())
	g.add(TrenchTile.sand())
	var tr := TurnResolver.new()
	tr.set_trench(g)
	tr.start_dive()
	tr.begin_turn()
	return tr


func test_a_lane_can_be_chosen_until_the_diver_is_inside_the_fork():
	var tr := _dive()
	assert_true(tr.choose_lane(0, 1))
	assert_eq(tr.trench.forks()[0].chosen, 1)
	tr.depth = 2
	assert_true(tr.choose_lane(0, 0), "standing right before the fork still allows it")
	tr.depth = 3
	assert_false(tr.choose_lane(0, 1), "locked once inside")
	assert_true(tr.choose_lane(0, 0), "keeping the current lane is fine")


func test_a_lane_cannot_be_switched_after_passing_the_fork():
	var tr := _dive()
	tr.depth = 5
	assert_false(tr.choose_lane(0, 1))


func test_a_turn_can_switch_lane_and_walk_into_it():
	var tr := _dive()
	var action: TurnAction = TurnAction.propellers(5, 0, Direction.DOWN, 4).choosing_lane(0, 1)
	var report := TurnMachine.execute(tr, action)
	assert_true(report.legal, report.reason)
	assert_eq(tr.depth, 4)
	assert_eq(tr.current_tile().highest_dots(), 3, "the second tile of the right lane")
	assert_eq(tr.trench.forks()[0].chosen, 1)


func test_without_a_lane_choice_the_turn_uses_the_current_route():
	var tr := _dive()
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 4))
	assert_true(report.legal)
	assert_true(tr.current_tile().is_empty_sand())
	assert_eq(tr.trench.forks()[0].chosen, 0)


func test_a_refused_lane_choice_leaves_the_dive_untouched():
	var tr := _dive()
	tr.depth = 3
	var before := [tr.depth, tr.o2, tr.conveyor.slot_names(), tr.trench.forks()[0].chosen, tr.turn_number]
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1).choosing_lane(0, 1))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_TARGET)
	assert_eq([tr.depth, tr.o2, tr.conveyor.slot_names(), tr.trench.forks()[0].chosen, tr.turn_number], before)


func test_an_unknown_fork_in_an_action_is_refused():
	var tr := _dive()
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1).choosing_lane(4, 0))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_TARGET)


func test_previewing_a_lane_switch_does_not_touch_the_real_trench():
	var tr := _dive()
	var report := TurnMachine.simulate(tr, TurnAction.propellers(5, 0, Direction.DOWN, 4).choosing_lane(0, 1))
	assert_true(report.legal)
	assert_eq(report.depth, 4)
	assert_eq(tr.trench.forks()[0].chosen, 0)
	assert_eq(tr.depth, 0)


func test_tile_effects_reset_in_both_lanes_when_a_dive_starts():
	var tr := _dive()
	var off_route: TrenchTile = tr.trench.forks()[0].lane_tiles(1)[0]
	off_route.treasures[0].weightless = true
	tr.start_dive()
	assert_false(off_route.treasures[0].weightless)
