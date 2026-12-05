extends GutTest

# Locked rules §1-2: five slots, soft-cycle flush on slots 3-5 (Slot 5 earns a power_cell), power_cell cap.

func _conveyor() -> ConveyorState:
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	return c


func test_default_belt_order():
	assert_eq(_conveyor().slot_names(), ConveyorState.strings([ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS]))


func test_playing_a_card_slides_it_to_slot_one_and_shifts_the_cards_to_its_left_right():
	var c := _conveyor()
	assert_eq(c.play_card(3), ConveyorState.ID_SALVAGE)
	assert_eq(c.slot_names(), ConveyorState.strings([ConveyorState.ID_SALVAGE, ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS]))


func test_strength_is_the_slot_number_plus_batteries_spent():
	var c := _conveyor()
	assert_eq(c.effective_strength(4, 0), 4)
	assert_eq(c.effective_strength(5, 3), 8, "no per-turn cap on boosting")


func test_batteries_are_capped_at_three_by_default():
	var c := _conveyor()
	for _i in 5:
		c.gain_power_cell()
	assert_eq(c.power_cells, 3)
	assert_eq(c.max_power_cells, 3)


func test_extra_battery_slots_raise_the_cap():
	var c := _conveyor()
	c.max_power_cells = 4
	for _i in 6:
		c.gain_power_cell()
	assert_eq(c.power_cells, 4)


func test_spending_batteries_needs_them_in_hand():
	var c := _conveyor()
	c.power_cells = 2
	assert_true(c.can_spend_power_cells(2))
	assert_false(c.can_spend_power_cells(3))
	assert_false(c.can_spend_power_cells(-1))
	assert_true(c.try_spend_power_cells(2))
	assert_eq(c.power_cells, 0)
	assert_false(c.try_spend_power_cells(1))


func test_flush_moves_slot_five_to_slot_one_unplayed_and_gains_a_battery():
	var c := _conveyor()
	c.flush()
	assert_eq(c.slot_names(), ConveyorState.strings([ConveyorState.ID_PROPELLERS, ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR]))
	assert_eq(c.power_cells, 1)


func test_flush_at_full_batteries_still_shifts_the_belt():
	var c := _conveyor()
	c.power_cells = 3
	c.flush()
	assert_eq(c.power_cells, 3)
	assert_eq(c.slots[0], ConveyorState.ID_PROPELLERS)


func test_gadget_belt_moves():
	var c := _conveyor()
	assert_true(c.slide_right(1, 2))
	assert_eq(c.slots[2], ConveyorState.ID_TOW)
	assert_false(c.slide_right(5, 2), "slot 5 has nowhere to go")
	var d := _conveyor()
	d.swap_ends()
	assert_eq([d.slots[0], d.slots[4]], ConveyorState.strings([ConveyorState.ID_PROPELLERS, ConveyorState.ID_TOW]))


func test_clone_is_independent():
	var c := _conveyor()
	c.power_cells = 2
	var d := c.clone()
	d.flush()
	assert_eq(c.power_cells, 2)
	assert_eq(c.slot_names()[0], ConveyorState.ID_TOW)
	assert_eq(d.max_power_cells, c.max_power_cells)


func test_a_dive_can_start_with_a_shorter_belt():
	var c := ConveyorState.new()
	c.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	assert_eq(c.slot_names(), ConveyorState.strings([ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_PROPELLERS]))
	assert_eq(c.effective_strength(3, 0), 3)


func test_a_short_belt_shifts_like_the_full_one():
	var c := ConveyorState.new()
	c.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	assert_eq(c.play_card(3), ConveyorState.ID_PROPELLERS)
	assert_eq(c.slot_names(), ConveyorState.strings([ConveyorState.ID_PROPELLERS, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE]))


func test_the_default_belt_is_still_the_five_card_order():
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	assert_eq(c.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))
	assert_eq(ConveyorState.POWER_CELL_FLUSH_SLOT, 5)


# --- soft-cycle flush (slots 3-5) ------------------------------------------------------

func test_only_slots_three_to_five_can_flush():
	var c := _conveyor()
	assert_false(c.can_flush(0))
	assert_false(c.can_flush(1))
	assert_false(c.can_flush(2))
	assert_true(c.can_flush(3))
	assert_true(c.can_flush(4))
	assert_true(c.can_flush(5))
	assert_false(c.can_flush(6))


func test_a_shorter_belt_only_flushes_the_slots_it_has():
	var four := ConveyorState.new()
	four.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER_SONAR)
	assert_true(four.can_flush(3))
	assert_true(four.can_flush(4))
	assert_false(four.can_flush(5))
	var three := ConveyorState.new()
	three.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	assert_true(three.can_flush(3))
	assert_false(three.can_flush(4))


func test_the_battery_slot_is_slot_five():
	assert_eq(ConveyorState.POWER_CELL_FLUSH_SLOT, 5)
	assert_eq(ConveyorState.FIRST_FLUSH_SLOT, 3)
	assert_true(ConveyorState.earns_power_cell(5))
	assert_false(ConveyorState.earns_power_cell(4))
	assert_false(ConveyorState.earns_power_cell(3))


func test_flushing_slot_four_only_cycles_it_to_slot_one():
	var c := _conveyor()
	assert_true(c.flush(4))
	assert_eq(c.slot_names(), ConveyorState.strings([ConveyorState.ID_SONAR, ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_PROPELLERS]))
	assert_eq(c.power_cells, 0)


func test_flushing_slot_three_only_cycles_it_to_slot_one():
	var c := _conveyor()
	assert_true(c.flush(3))
	assert_eq(c.slot_names(), ConveyorState.strings([ConveyorState.ID_SALVAGE, ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR, ConveyorState.ID_PROPELLERS]))
	assert_eq(c.power_cells, 0)


func test_flushing_slot_five_gains_a_battery_and_a_cycle_does_not_even_at_the_cap():
	var c := _conveyor()
	assert_true(c.flush(5))
	assert_eq(c.power_cells, 1)
	var capped := _conveyor()
	capped.power_cells = 3
	capped.flush(4)
	capped.flush(5)
	assert_eq(capped.power_cells, 3)


func test_a_refused_flush_changes_nothing():
	var c := _conveyor()
	assert_false(c.flush(2))
	assert_false(c.flush(1))
	assert_eq(c.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))
	assert_eq(c.power_cells, 0)


func test_the_default_flush_is_still_slot_five():
	var c := _conveyor()
	c.flush()
	assert_eq(c.slots[0], ConveyorState.ID_PROPELLERS)
	assert_eq(c.power_cells, 1)


func test_req_belt_001_belt_size_constant_is_five():
	assert_eq(ConveyorState.BELT_SIZE, 5)
	assert_eq(ConveyorState.DEFAULT_ORDER.size(), ConveyorState.BELT_SIZE)
	assert_eq(ConveyorState.POWER_CELL_FLUSH_SLOT, ConveyorState.BELT_SIZE)


func test_req_belt_010_a_four_slot_belt_drops_sonar_and_the_last_slot_earns_the_power_cell():
	ConveyorState.belt_size = 4
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	assert_eq(c.slots.size(), 4)
	assert_false(c.slots.has(ConveyorState.ID_SONAR))
	assert_eq(c.slots[3], ConveyorState.ID_PROPELLERS)
	assert_true(c.can_flush(4))
	assert_false(c.can_flush(5))
	assert_true(c.flush())
	assert_eq(c.power_cells, 1)
	assert_true(c.flush(3))
	assert_eq(c.power_cells, 1, "only the last slot earns")
	ConveyorState.belt_size = ConveyorState.BELT_SIZE


func test_a_belt_left_at_the_shipped_size_is_the_default_order():
	assert_eq(ConveyorState.belt_size, ConveyorState.BELT_SIZE)
	assert_eq(ConveyorState.default_order(), ConveyorState.DEFAULT_ORDER)
	assert_eq(ConveyorState.power_cell_slot(), 5)
