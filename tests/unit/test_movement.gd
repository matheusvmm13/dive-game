extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const PROPS := ConveyorState.ID_PROPELLERS


func test_propellers_moves_down_by_strength_minus_weight():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	tr.set_carried(Factory.weighted(2))
	# Propellers sits in slot 5 by default: S=5, W=2 -> 3 tiles.
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 3))
	assert_eq(tr.depth, 8)
	assert_eq(tr.conveyor.slots[0], PROPS, "played card slides to slot 1")


func test_propellers_rejects_more_spaces_than_move_spaces():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	tr.set_carried(Factory.weighted(2))
	assert_false(tr.play_propellers(5, 0, Direction.DOWN, 4))
	assert_eq(tr.depth, 5)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER, "illegal play leaves conveyor untouched")


func test_propellers_spends_batteries_to_raise_strength():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	tr.set_carried(Factory.weighted(2))
	tr.conveyor.batteries = 3
	# S = 5 + 2 = 7, W = 2 -> 5 tiles.
	assert_true(tr.play_propellers(5, 2, Direction.DOWN, 5))
	assert_eq(tr.depth, 10)
	assert_eq(tr.conveyor.batteries, 1)


func test_propellers_cannot_spend_more_batteries_than_held():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	tr.conveyor.batteries = 1
	assert_false(tr.play_propellers(5, 2, Direction.DOWN, 1))
	assert_eq(tr.conveyor.batteries, 1)
	assert_eq(tr.depth, 5)


func test_propellers_must_be_the_card_in_the_chosen_slot():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	assert_false(tr.play_propellers(4, 0, Direction.DOWN, 1), "slot 4 holds Sonar")
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_movement_stops_on_last_tile_at_trench_end():
	var tr := Factory.resolver_on(Factory.straight(24), 22)
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 5))
	assert_eq(tr.depth, 24, "cannot step past the bottom of the trench")
	assert_false(tr.extracted)


func test_moving_up_past_the_submarine_extracts_at_depth_zero():
	var tr := Factory.resolver_on(Factory.straight(24), 2)
	assert_true(tr.play_propellers(5, 0, Direction.UP, 5))
	assert_eq(tr.depth, 0, "never a negative depth")
	assert_true(tr.extracted)


func test_zero_move_propellers_is_legal_and_still_shifts_the_conveyor():
	var tr := Factory.resolver_on(Factory.straight(24), 10)
	tr.set_carried(Factory.weighted(5))
	# S=5, W=5 -> MoveSpaces 0. The play is legal but only rotates the conveyor.
	assert_eq(ActionCards.propellers_move_spaces(5, tr.total_weight()), 0)
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 0))
	assert_eq(tr.depth, 10)
	assert_eq(tr.conveyor.slots[0], PROPS)
	assert_false(tr.play_propellers(1, 0, Direction.DOWN, 1), "one tile is beyond MoveSpaces 0")


func test_tow_cable_ascends_ignoring_carried_weight():
	var tr := Factory.resolver_on(Factory.straight(24), 9)
	tr.set_carried(Factory.weighted(4))
	tr.conveyor.slots = [
		ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR,
		ConveyorState.ID_PROPELLERS, TOW,
	] as Array[String]
	# S=5 -> ceil(5/2)=3 even though W=4 would pin Propellers at 1.
	assert_true(tr.play_tow_cable(5, 0, 3))
	assert_eq(tr.depth, 6)
	assert_eq(tr.conveyor.slots[0], TOW)


func test_tow_cable_rejects_more_than_ascend_spaces():
	var tr := Factory.resolver_on(Factory.straight(24), 9)
	assert_true(tr.conveyor.slots[0] == TOW)
	assert_false(tr.play_tow_cable(1, 0, 2), "S=1 only ascends 1")
	assert_eq(tr.depth, 9)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_tow_cable_reaching_the_sub_extracts():
	var tr := Factory.resolver_on(Factory.straight(24), 2)
	assert_true(tr.play_tow_cable(1, 0, 1))
	assert_eq(tr.depth, 1)
	assert_false(tr.extracted)
	assert_true(tr.play_tow_cable(1, 0, 1))
	assert_eq(tr.depth, 0)
	assert_true(tr.extracted)
