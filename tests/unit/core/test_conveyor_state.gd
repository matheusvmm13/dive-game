extends GutTest

# Locked rules §1-2: five slots, flush from slot 5 only, battery cap.

func _conveyor() -> ConveyorState:
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	return c


func test_default_belt_order():
	assert_eq(_conveyor().slot_names(), [ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS])


func test_playing_a_card_slides_it_to_slot_one_and_shifts_the_cards_to_its_left_right():
	var c := _conveyor()
	assert_eq(c.play_card(3), ConveyorState.ID_SALVAGE)
	assert_eq(c.slot_names(), [ConveyorState.ID_SALVAGE, ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS])


func test_strength_is_the_slot_number_plus_batteries_spent():
	var c := _conveyor()
	assert_eq(c.effective_strength(4, 0), 4)
	assert_eq(c.effective_strength(5, 3), 8, "no per-turn cap on boosting")


func test_batteries_are_capped_at_three_by_default():
	var c := _conveyor()
	for _i in 5:
		c.gain_battery()
	assert_eq(c.batteries, 3)
	assert_eq(c.max_batteries, 3)


func test_extra_battery_slots_raise_the_cap():
	var c := _conveyor()
	c.max_batteries = 4
	for _i in 6:
		c.gain_battery()
	assert_eq(c.batteries, 4)


func test_spending_batteries_needs_them_in_hand():
	var c := _conveyor()
	c.batteries = 2
	assert_true(c.can_spend_batteries(2))
	assert_false(c.can_spend_batteries(3))
	assert_false(c.can_spend_batteries(-1))
	assert_true(c.try_spend_batteries(2))
	assert_eq(c.batteries, 0)
	assert_false(c.try_spend_batteries(1))


func test_flush_moves_slot_five_to_slot_one_unplayed_and_gains_a_battery():
	var c := _conveyor()
	c.flush()
	assert_eq(c.slot_names(), [ConveyorState.ID_PROPELLERS, ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR])
	assert_eq(c.batteries, 1)


func test_flush_at_full_batteries_still_shifts_the_belt():
	var c := _conveyor()
	c.batteries = 3
	c.flush()
	assert_eq(c.batteries, 3)
	assert_eq(c.slots[0], ConveyorState.ID_PROPELLERS)


func test_gadget_belt_moves():
	var c := _conveyor()
	assert_true(c.slide_right(1, 2))
	assert_eq(c.slots[2], ConveyorState.ID_TOW)
	assert_false(c.slide_right(5, 2), "slot 5 has nowhere to go")
	var d := _conveyor()
	d.swap_ends()
	assert_eq([d.slots[0], d.slots[4]], [ConveyorState.ID_PROPELLERS, ConveyorState.ID_TOW])


func test_clone_is_independent():
	var c := _conveyor()
	c.batteries = 2
	var d := c.clone()
	d.flush()
	assert_eq(c.batteries, 2)
	assert_eq(c.slot_names()[0], ConveyorState.ID_TOW)
	assert_eq(d.max_batteries, c.max_batteries)


func test_a_dive_can_start_with_a_shorter_belt():
	var c := ConveyorState.new()
	c.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	assert_eq(c.slot_names(), [ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_PROPELLERS])
	assert_eq(c.effective_strength(3, 0), 3)


func test_a_short_belt_shifts_like_the_full_one():
	var c := ConveyorState.new()
	c.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	assert_eq(c.play_card(3), ConveyorState.ID_PROPELLERS)
	assert_eq(c.slot_names(), [ConveyorState.ID_PROPELLERS, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE])


func test_the_default_belt_is_still_the_five_card_order():
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	assert_eq(c.slot_names(), ConveyorState.DEFAULT_ORDER)
	assert_eq(ConveyorState.FLUSH_SLOT, 5)
