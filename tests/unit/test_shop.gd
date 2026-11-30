extends GutTest

const PROPS := ConveyorState.ID_PROPELLERS
const TOW := ConveyorState.ID_TOW
const SALVAGE := ConveyorState.ID_SALVAGE
const REBREATHER := ConveyorState.ID_REBREATHER
const SONAR := ConveyorState.ID_SONAR


func _intermission_state(points: int) -> RunState:
	var state := RunState.new()
	state.dive_number = 1
	state.dive_active = false
	state.banked_points = points
	return state


func test_cards_start_at_level_one():
	var state := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER:
		assert_eq(state.level_of(id), 1)


func test_upgrade_costs_are_8_then_12_then_16():
	var state := _intermission_state(100)
	assert_eq(Shop.upgrade_cost(state), 8)
	assert_true(Shop.upgrade_card(state, PROPS))
	assert_eq(Shop.upgrade_cost(state), 12)
	assert_true(Shop.upgrade_card(state, TOW))
	assert_eq(Shop.upgrade_cost(state), 16)
	assert_true(Shop.upgrade_card(state, SALVAGE))
	assert_eq(state.banked_points, 100 - 36)
	assert_eq(state.level_of(PROPS), 2)


func test_at_most_three_of_five_cards_can_be_upgraded():
	var state := _intermission_state(200)
	Shop.upgrade_card(state, PROPS)
	Shop.upgrade_card(state, TOW)
	Shop.upgrade_card(state, SALVAGE)
	assert_eq(Shop.upgrade_cost(state), -1, "no upgrades left")
	assert_false(Shop.upgrade_card(state, REBREATHER))
	assert_eq(state.level_of(REBREATHER), 1)
	assert_eq(state.banked_points, 200 - 36, "a refused upgrade costs nothing")


func test_upgrade_needs_enough_banked_points():
	var state := _intermission_state(7)
	assert_false(Shop.upgrade_card(state, PROPS))
	assert_eq(state.banked_points, 7)
	assert_eq(state.level_of(PROPS), 1)


func test_a_card_cannot_be_upgraded_twice_and_unknown_cards_are_refused():
	var state := _intermission_state(100)
	assert_true(Shop.upgrade_card(state, SONAR))
	assert_false(Shop.upgrade_card(state, SONAR))
	assert_false(Shop.upgrade_card(state, "Harpoon"))
	assert_eq(state.banked_points, 92)


func test_shop_is_only_open_between_dives_one_and_two_and_two_and_three():
	var state := RunState.new()
	assert_false(Shop.is_open(state), "before the first dive")
	state.dive_number = 1
	state.dive_active = true
	assert_false(Shop.is_open(state), "mid-dive")
	state.dive_active = false
	assert_true(Shop.is_open(state), "after dive 1")
	state.dive_number = 2
	assert_true(Shop.is_open(state), "after dive 2")
	state.dive_number = 3
	assert_false(Shop.is_open(state), "after dive 3 the run is over")


func test_a_closed_shop_refuses_upgrades():
	var state := RunState.new()
	state.banked_points = 100
	assert_false(Shop.upgrade_card(state, PROPS))
	assert_eq(state.banked_points, 100)
