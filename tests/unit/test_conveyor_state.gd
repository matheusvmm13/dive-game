extends GutTest

func _conveyor() -> ConveyorState:
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	return c


func test_default_dive_start_order():
	var c := _conveyor()
	assert_eq(c.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_play_slot_5_moves_propellers_to_slot_1_and_shifts_left():
	var c := _conveyor()
	var played := c.play_card(5)
	assert_eq(played, ConveyorState.ID_PROPELLERS)
	assert_eq(c.slot_names(), [
		ConveyorState.ID_PROPELLERS,
		ConveyorState.ID_TOW,
		ConveyorState.ID_REBREATHER,
		ConveyorState.ID_SALVAGE,
		ConveyorState.ID_SONAR,
	])


func test_play_slot_3_only_shifts_cards_to_its_left():
	var c := _conveyor()
	c.play_card(3)
	assert_eq(c.slot_names(), [
		ConveyorState.ID_SALVAGE,
		ConveyorState.ID_TOW,
		ConveyorState.ID_REBREATHER,
		ConveyorState.ID_SONAR,
		ConveyorState.ID_PROPELLERS,
	])


func test_recycle_slot_5_shifts_without_effect_and_gains_battery():
	var c := _conveyor()
	c.batteries = 0
	assert_true(c.recycle(5, 3), "recycle from depth > 0 should succeed")
	assert_eq(c.batteries, 1)
	assert_eq(c.slot_names(), [
		ConveyorState.ID_PROPELLERS,
		ConveyorState.ID_TOW,
		ConveyorState.ID_REBREATHER,
		ConveyorState.ID_SALVAGE,
		ConveyorState.ID_SONAR,
	])


func test_recycle_illegal_from_slot_1_or_depth_0():
	var c := _conveyor()
	c.batteries = 0
	assert_false(c.recycle(1, 5), "slot 1 recycle illegal")
	assert_eq(c.batteries, 0)
	assert_eq(c.slot_names()[0], ConveyorState.ID_TOW)
	assert_false(c.recycle(5, 0), "depth 0 recycle illegal")
	assert_eq(c.batteries, 0)


func test_effective_strength_slot_plus_batteries_spent_capped():
	var c := _conveyor()
	c.batteries = 5
	assert_eq(c.effective_strength(5, 0), 5)
	assert_eq(c.effective_strength(5, 2), 7)
	assert_eq(c.effective_strength(5, 3), 7, "max spend per turn is 2")
	assert_true(c.try_spend_batteries(2))
	assert_eq(c.batteries, 3)
	assert_false(c.try_spend_batteries(3), "cannot spend more than 2")
