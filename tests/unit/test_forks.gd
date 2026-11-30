extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const LEFT := ForkBlock.LEFT
const RIGHT := ForkBlock.RIGHT


## Rows 1-3 single, fork rows 4-6 (right lane has a down-current on its 2nd tile), rows 7-8 single.
func _resolver_above_fork(depth: int = 3) -> TurnResolver:
	var right: Array[TrenchTile] = [
		TrenchTile.plain(), TrenchTile.with_current(Direction.DOWN, 1), TrenchTile.plain(),
	]
	var g := Factory.with_fork(3, Factory.tiles(3), right, 2)
	return Factory.resolver_on(g, depth)


func test_lanes_default_to_left_after_start_dive():
	var tr := _resolver_above_fork()
	assert_eq(tr.lane_choices, [LEFT] as Array[int])


func test_player_can_choose_a_lane_while_above_the_fork():
	var tr := _resolver_above_fork(3)
	assert_true(tr.choose_lane(0, RIGHT))
	assert_eq(tr.lane_choices[0], RIGHT)


func test_chosen_lane_decides_which_tiles_the_player_lands_on():
	var tr := _resolver_above_fork(3)
	assert_true(tr.choose_lane(0, RIGHT))
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 2)) # depth 5 = right lane's current
	tr.resolve_environment()
	assert_eq(tr.depth, 6, "down-current pushes one tile")


func test_left_lane_has_no_current_so_the_same_move_stays_put():
	var tr := _resolver_above_fork(3)
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 2))
	tr.resolve_environment()
	assert_eq(tr.depth, 5)


func test_lane_is_locked_once_the_player_is_inside_the_fork():
	var tr := _resolver_above_fork(3)
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 1)) # depth 4 = fork entry
	assert_false(tr.choose_lane(0, RIGHT))
	assert_eq(tr.lane_choices[0], LEFT)


func test_lane_unlocks_again_after_climbing_back_above_the_fork():
	var tr := _resolver_above_fork(5)
	tr.conveyor.slots = [
		ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE,
		ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS,
	] as Array[String]
	assert_false(tr.choose_lane(0, RIGHT), "depth 5 is inside the fork")
	assert_true(tr.play_tow_cable(1, 0, 1)) # depth 4
	assert_true(tr.play_tow_cable(1, 0, 1)) # depth 3
	assert_true(tr.choose_lane(0, RIGHT))


func test_choose_lane_rejects_unknown_forks_and_lanes():
	var tr := _resolver_above_fork(3)
	assert_false(tr.choose_lane(1, RIGHT))
	assert_false(tr.choose_lane(-1, RIGHT))
	assert_false(tr.choose_lane(0, 2))


func test_trench_end_depends_on_the_chosen_lane():
	var left := Factory.tiles(1)
	var g := Factory.with_fork(3, left, Factory.tiles(3), 2)
	var tr := Factory.resolver_on(g, 0)
	assert_eq(tr.trench_end(), 6)
	assert_true(tr.choose_lane(0, RIGHT))
	assert_eq(tr.trench_end(), 8)


func test_start_dive_resets_lane_choices_to_the_collapsed_layout():
	var left: Array[TrenchTile] = [TrenchTile.empty(), TrenchTile.empty()]
	var g := Factory.with_fork(1, left, Factory.tiles(2), 1)
	var tr := Factory.resolver_on(g, 0)
	assert_eq(tr.lane_choices.size(), 1)
	g.collapse()
	tr.start_dive()
	assert_eq(tr.lane_choices.size(), 0, "fork unwrapped, so no lane to choose")
