extends GutTest

const CANVAS := Rect2(0, 0, 270, 480)


func test_the_regions_stack_to_fill_the_portrait_canvas():
	assert_eq(UiMetrics.SIZE, Vector2i(270, 480))
	assert_eq(UiMetrics.HUD.end.y, UiMetrics.TRENCH.position.y)
	assert_eq(UiMetrics.TRENCH.end.y, UiMetrics.TRAY.position.y)
	assert_eq(UiMetrics.TRAY.end.y, UiMetrics.CONVEYOR.position.y)
	assert_eq(UiMetrics.CONVEYOR.end.y, 480.0)


func test_the_conveyor_sits_in_the_bottom_thumb_zone():
	assert_gt(UiMetrics.CONVEYOR.position.y, 480.0 * 0.7)


func test_five_slots_fit_across_the_conveyor_without_overlap():
	for slot in range(1, 6):
		var rect := UiMetrics.slot_rect(slot)
		assert_true(UiMetrics.CONVEYOR.encloses(rect), "slot %d" % slot)
		if slot < 5:
			assert_false(rect.intersects(UiMetrics.slot_rect(slot + 1)))
		assert_eq(UiMetrics.slot_at(rect.position + rect.size / 2.0), slot)
	assert_eq(UiMetrics.slot_at(Vector2(135, 50)), 0)


func test_only_slot_five_has_a_flush_tab_and_it_sits_above_that_card():
	var tab := UiMetrics.flush_tab_rect()
	assert_true(UiMetrics.CONVEYOR.encloses(tab))
	assert_true(tab.end.y <= UiMetrics.slot_rect(5).position.y)
	assert_true(tab.position.x >= UiMetrics.slot_rect(5).position.x - 4.0)
	assert_true(UiMetrics.flush_tab_hit(tab.get_center()))
	assert_false(UiMetrics.flush_tab_hit(UiMetrics.slot_rect(4).get_center()))
	assert_false(tab.intersects(UiMetrics.slot_rect(5)))


func test_rows_map_to_one_column_of_tiles():
	for row in [0, 3, 10]:
		var rect := UiMetrics.tile_rect(row, 0)
		assert_true(UiMetrics.TRENCH.encloses(rect) or row > 14, "row %d" % row)
		assert_eq(UiMetrics.row_at(rect.get_center(), 0), row)
	assert_eq(UiMetrics.row_at(Vector2(5, 300), 0), UiMetrics.row_at(Vector2(260, 300), 0), "any x hits the row")
	assert_eq(UiMetrics.row_at(Vector2(100, 10), 0), -1, "the HUD is not the trench")


func test_scrolled_rows_shift_the_tiles():
	assert_eq(UiMetrics.tile_rect(7, 7).position.y, UiMetrics.tile_rect(0, 0).position.y)
	assert_eq(UiMetrics.row_at(UiMetrics.tile_rect(9, 7).get_center(), 7), 9)


func test_tray_buttons_are_distinct_hit_targets_inside_the_tray():
	for i in 3:
		assert_true(UiMetrics.TRAY.encloses(UiMetrics.gadget_rect(i)))
		assert_eq(UiMetrics.tray_hit(UiMetrics.gadget_rect(i).get_center()), Vector2i(UiMetrics.BTN_GADGET, i))
	for spend in [1, 2, 3]:
		assert_true(UiMetrics.TRAY.encloses(UiMetrics.battery_button_rect(spend)))
		assert_eq(UiMetrics.tray_hit(UiMetrics.battery_button_rect(spend).get_center()), Vector2i(UiMetrics.BTN_BATTERY, spend))
	assert_true(UiMetrics.TRAY.encloses(UiMetrics.mode_button_rect()))
	assert_eq(UiMetrics.tray_hit(UiMetrics.mode_button_rect().get_center()), Vector2i(UiMetrics.BTN_MODE, 0))
	assert_eq(UiMetrics.tray_hit(Vector2(1, 1)), Vector2i(-1, -1))
	assert_false(UiMetrics.battery_button_rect(3).intersects(UiMetrics.battery_button_rect(2)))
	assert_false(UiMetrics.gadget_rect(2).intersects(UiMetrics.battery_button_rect(1)))


func test_confirm_banner_floats_over_the_trench_above_the_tray():
	assert_true(UiMetrics.TRENCH.encloses(UiMetrics.confirm_rect()))
	assert_true(UiMetrics.confirm_hit(UiMetrics.confirm_rect().get_center()))


func test_three_backpack_bubbles_live_in_the_hud():
	for i in 3:
		assert_true(UiMetrics.HUD.encloses(UiMetrics.loot_rect(i)))
		assert_eq(UiMetrics.loot_at(UiMetrics.loot_rect(i).get_center()), i)
	assert_false(UiMetrics.loot_rect(0).intersects(UiMetrics.loot_rect(1)))
	assert_eq(UiMetrics.loot_at(Vector2(200, 20)), -1)


func test_reward_cards_stack_on_the_intermission_screen():
	for i in 3:
		var rect := UiMetrics.reward_rect(i)
		assert_true(CANVAS.encloses(rect))
		assert_eq(UiMetrics.reward_at(rect.get_center()), i)
		if i < 2:
			assert_false(rect.intersects(UiMetrics.reward_rect(i + 1)))
	assert_false(UiMetrics.reward_rect(2).intersects(UiMetrics.continue_rect()))
	assert_true(UiMetrics.continue_hit(UiMetrics.continue_rect().get_center()))
	assert_eq(UiMetrics.reward_at(Vector2(2, 2)), -1)


func test_result_and_offer_controls_fit_the_canvas():
	assert_true(CANVAS.encloses(UiMetrics.result_button_rect()))
	assert_true(UiMetrics.result_button_hit(UiMetrics.result_button_rect().get_center()))
	for i in 3:
		assert_true(CANVAS.encloses(UiMetrics.offer_option_rect(i)))
		assert_eq(UiMetrics.offer_option_at(UiMetrics.offer_option_rect(i).get_center()), i)
		assert_true(CANVAS.encloses(UiMetrics.offer_hand_rect(i)))
		assert_eq(UiMetrics.offer_hand_at(UiMetrics.offer_hand_rect(i).get_center()), i)
	assert_true(UiMetrics.offer_done_hit(UiMetrics.offer_done_rect().get_center()))


func test_the_tutorial_prompt_sits_in_the_water_below_the_tutorial_trench():
	var last_tile := UiMetrics.tile_rect(TutorialLevel.LAYOUT.size(), 0)
	assert_true(UiMetrics.PROMPT.position.y > last_tile.end.y)
	assert_true(UiMetrics.TRENCH.encloses(UiMetrics.PROMPT))
	assert_true(UiMetrics.PROMPT.end.y <= UiMetrics.confirm_rect().position.y)
	assert_true(UiMetrics.PROMPT.encloses(UiMetrics.PROMPT_SKIP))
	assert_true(UiMetrics.prompt_hit(UiMetrics.PROMPT.position + Vector2(5, 5)))
	assert_false(UiMetrics.prompt_hit(Vector2(5, 5)))
	assert_true(UiMetrics.prompt_skip_hit(UiMetrics.PROMPT_SKIP.get_center()))
	assert_false(UiMetrics.prompt_skip_hit(UiMetrics.PROMPT.position + Vector2(5, 5)))


func test_spotlight_targets_are_inside_the_canvas():
	assert_true(UiMetrics.HUD.encloses(UiMetrics.o2_bar_rect()))
	for slot in range(1, 6):
		assert_true(CANVAS.encloses(UiMetrics.spotlight_slot_rect(slot)))
		assert_true(UiMetrics.spotlight_slot_rect(slot).encloses(UiMetrics.slot_rect(slot)))
	assert_true(CANVAS.encloses(UiMetrics.submarine_rect(0)))


func test_tile_rows_can_be_fractional_for_animation():
	var between := UiMetrics.tile_rect(2.5, 0)
	assert_eq(between.position.y, (UiMetrics.tile_rect(2, 0).position.y + UiMetrics.tile_rect(3, 0).position.y) / 2.0)
