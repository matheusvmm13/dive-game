extends GutTest


func _belt(order: Array[StringName] = ConveyorState.DEFAULT_ORDER) -> ConveyorState:
	var c := ConveyorState.new()
	c.reset_to_dive_default(order)
	return c


func test_slot_five_is_labelled_for_the_battery_and_three_and_four_for_cycling():
	assert_eq(FlushLabels.for_slot(5), "+1 BAT")
	assert_eq(FlushLabels.for_slot(4), "CYCLE")
	assert_eq(FlushLabels.for_slot(3), "CYCLE")
	assert_eq(FlushLabels.for_slot(2), "")
	assert_eq(FlushLabels.for_slot(1), "")


func test_a_full_belt_offers_tabs_on_three_four_and_five():
	assert_eq(FlushLabels.tab_slots(_belt()), [3, 4, 5] as Array[int])


func test_a_shorter_belt_offers_only_the_slots_it_has():
	assert_eq(FlushLabels.tab_slots(_belt(ConveyorState.TUTORIAL_ORDER_SONAR)), [3, 4] as Array[int])
	assert_eq(FlushLabels.tab_slots(_belt(ConveyorState.TUTORIAL_ORDER)), [3] as Array[int])


func test_the_battery_tab_is_marked_wasted_only_at_the_cap():
	var c := _belt()
	assert_false(FlushLabels.power_cell_wasted(5, c))
	c.power_cells = c.max_power_cells
	assert_true(FlushLabels.power_cell_wasted(5, c))
	assert_false(FlushLabels.power_cell_wasted(4, c), "a cycle never had a Power Cell to waste")


func test_each_flush_has_a_plain_one_line_hint():
	assert_eq(FlushLabels.hint(5), "FLUSH SLOT 5: +1 POWER CELL")
	assert_eq(FlushLabels.hint(4), "FLUSH SLOT 4: CYCLE, NO POWER CELL")
	assert_eq(FlushLabels.hint(3), "FLUSH SLOT 3: CYCLE, NO POWER CELL")
	for slot in [3, 4, 5]:
		assert_lte(_text_width(FlushLabels.hint(slot), 8), 150.0 * 1.6, "wraps into two lines of the tray hint")


func _text_width(text: String, size: int) -> float:
	var font := load("res://assets/fonts/Silkscreen-Regular.ttf") as Font
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
