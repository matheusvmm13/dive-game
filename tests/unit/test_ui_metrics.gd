extends GutTest


func _centre(rect: Rect2) -> Vector2:
	return rect.position + rect.size / 2.0


func test_the_four_zones_tile_the_270_by_480_portrait_canvas():
	assert_eq(UiMetrics.SIZE, Vector2i(270, 480))
	assert_eq(UiMetrics.HUD.position.y, 0.0)
	assert_eq(UiMetrics.HUD.end.y, UiMetrics.TRENCH.position.y)
	assert_eq(UiMetrics.TRENCH.end.y, UiMetrics.TRAY.position.y)
	assert_eq(UiMetrics.TRAY.end.y, UiMetrics.CONVEYOR.position.y)
	assert_eq(UiMetrics.CONVEYOR.end.y, 480.0)
	for zone in [UiMetrics.HUD, UiMetrics.TRENCH, UiMetrics.TRAY, UiMetrics.CONVEYOR]:
		assert_eq(zone.size.x, 270.0)


func test_the_conveyor_takes_the_bottom_quarter_for_one_thumb():
	assert_eq(UiMetrics.CONVEYOR.size.y / 480.0, 0.25)


func test_five_card_slots_sit_side_by_side_inside_the_conveyor():
	var previous_right := 0.0
	for slot in range(1, 6):
		var rect := UiMetrics.slot_rect(slot)
		assert_true(UiMetrics.CONVEYOR.encloses(rect), "slot %d" % slot)
		assert_true(rect.position.x >= previous_right, "slot %d does not overlap" % slot)
		previous_right = rect.end.x
		assert_true(rect.size.x >= 44.0, "wide enough for a thumb")


func test_taps_map_back_to_their_slot():
	for slot in range(1, 6):
		assert_eq(UiMetrics.slot_at(_centre(UiMetrics.slot_rect(slot))), slot)
	assert_eq(UiMetrics.slot_at(Vector2(135, 100)), 0, "the trench is not a slot")


func test_recycle_tabs_exist_for_slots_two_to_five_only():
	assert_eq(UiMetrics.recycle_tab_at(_centre(UiMetrics.recycle_tab_rect(1))), 0)
	for slot in range(2, 6):
		assert_eq(UiMetrics.recycle_tab_at(_centre(UiMetrics.recycle_tab_rect(slot))), slot)
		assert_false(UiMetrics.recycle_tab_rect(slot).intersects(UiMetrics.slot_rect(slot)), "the tab sits above the card")


func test_trench_tiles_have_a_rect_per_row_and_column():
	var rect := UiMetrics.tile_rect(5, TrenchLayout.CENTRE, 0)
	assert_eq(rect.position.y, UiMetrics.TRENCH.position.y + 5 * UiMetrics.ROW_HEIGHT + 1)
	assert_eq(_centre(rect).x, UiMetrics.COLUMN_CENTRES[TrenchLayout.CENTRE])
	assert_true(UiMetrics.TRENCH.encloses(rect))
	assert_eq(UiMetrics.tile_rect(9, TrenchLayout.CENTRE, 4).position.y, rect.position.y, "scrolling shifts rows up")


func test_the_three_columns_do_not_overlap():
	var left := UiMetrics.tile_rect(2, TrenchLayout.LEFT_LANE, 0)
	var middle := UiMetrics.tile_rect(2, TrenchLayout.CENTRE, 0)
	var right := UiMetrics.tile_rect(2, TrenchLayout.RIGHT_LANE, 0)
	assert_true(left.end.x <= middle.position.x)
	assert_true(middle.end.x <= right.position.x)
	assert_true(right.end.x <= 270.0 and left.position.x >= 0.0)


func test_taps_map_back_to_row_and_column():
	for column in [TrenchLayout.LEFT_LANE, TrenchLayout.CENTRE, TrenchLayout.RIGHT_LANE]:
		var tapped := UiMetrics.tile_at(_centre(UiMetrics.tile_rect(7, column, 3)), 3)
		assert_eq(tapped, Vector2i(7, column))
	assert_eq(UiMetrics.tile_at(Vector2(135, 20), 0), Vector2i(-1, -1), "above the trench")


func test_the_trench_shows_sixteen_rows():
	assert_eq(UiMetrics.VISIBLE_ROWS * UiMetrics.ROW_HEIGHT, 256)
	assert_true(UiMetrics.VISIBLE_ROWS * UiMetrics.ROW_HEIGHT <= UiMetrics.TRENCH.size.y)


func test_tray_buttons_fit_the_tray_and_map_back():
	for i in 3:
		var rect := UiMetrics.gadget_rect(i)
		assert_true(UiMetrics.TRAY.encloses(rect))
		assert_eq(UiMetrics.tray_hit(_centre(rect)), Vector2i(UiMetrics.BTN_GADGET, i))
	for n in [1, 2]:
		var rect := UiMetrics.battery_button_rect(n)
		assert_true(UiMetrics.TRAY.encloses(rect))
		assert_eq(UiMetrics.tray_hit(_centre(rect)), Vector2i(UiMetrics.BTN_BATTERY, n))
	assert_true(UiMetrics.TRAY.encloses(UiMetrics.mode_button_rect()))
	assert_eq(UiMetrics.tray_hit(_centre(UiMetrics.mode_button_rect())), Vector2i(UiMetrics.BTN_MODE, 0))
	assert_eq(UiMetrics.tray_hit(Vector2(110, 330)), Vector2i(-1, -1), "the battery readout is not a button")


func test_tray_buttons_do_not_overlap_each_other():
	var rects: Array[Rect2] = [UiMetrics.gadget_rect(0), UiMetrics.gadget_rect(1), UiMetrics.gadget_rect(2),
		UiMetrics.battery_button_rect(1), UiMetrics.battery_button_rect(2), UiMetrics.mode_button_rect()]
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "buttons %d and %d" % [i, j])


func test_the_confirm_banner_floats_above_the_tray_inside_the_trench():
	assert_true(UiMetrics.TRENCH.encloses(UiMetrics.confirm_rect()))
	assert_eq(UiMetrics.confirm_hit(_centre(UiMetrics.confirm_rect())), true)
	assert_false(UiMetrics.confirm_hit(Vector2(10, 100)))


func test_carried_loot_bubbles_sit_in_the_hud_and_map_back_to_their_index():
	for i in 6:
		var rect := UiMetrics.loot_rect(i)
		assert_true(UiMetrics.HUD.encloses(rect))
		assert_eq(UiMetrics.loot_at(_centre(rect)), i)
	assert_eq(UiMetrics.loot_at(Vector2(200, 10)), -1)
	assert_false(UiMetrics.loot_rect(0).intersects(UiMetrics.loot_rect(1)))


func test_shop_rows_stack_without_overlap_and_map_back():
	var rects: Array[Rect2] = []
	for i in 5:
		rects.append(UiMetrics.shop_upgrade_rect(i))
		assert_eq(UiMetrics.shop_hit(_centre(rects[-1])), Vector2i(UiMetrics.SHOP_UPGRADE, i))
	for i in 3:
		rects.append(UiMetrics.shop_gear_rect(i))
		assert_eq(UiMetrics.shop_hit(_centre(rects[-1])), Vector2i(UiMetrics.SHOP_GEAR, i))
	rects.append(UiMetrics.shop_next_rect())
	assert_eq(UiMetrics.shop_hit(_centre(UiMetrics.shop_next_rect())), Vector2i(UiMetrics.SHOP_NEXT, 0))
	for i in rects.size():
		assert_true(Rect2(0, 0, 270, 480).encloses(rects[i]))
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "rows %d and %d" % [i, j])
	assert_eq(UiMetrics.shop_hit(Vector2(2, 2)), Vector2i(-1, -1))


func test_offer_dialog_regions_map_back_and_stay_on_screen():
	for i in 3:
		assert_eq(UiMetrics.offer_option_at(_centre(UiMetrics.offer_option_rect(i))), i)
		assert_true(Rect2(0, 0, 270, 480).encloses(UiMetrics.offer_option_rect(i)))
	for j in 3:
		assert_eq(UiMetrics.offer_hand_at(_centre(UiMetrics.offer_hand_rect(j))), j)
	assert_true(UiMetrics.offer_done_hit(_centre(UiMetrics.offer_done_rect())))
	assert_false(UiMetrics.offer_done_hit(Vector2(5, 5)))
	assert_false(UiMetrics.offer_option_rect(2).intersects(UiMetrics.offer_hand_rect(0)))
	assert_false(UiMetrics.offer_hand_rect(0).intersects(UiMetrics.offer_done_rect()))


func test_the_result_button_is_on_screen():
	assert_true(Rect2(0, 0, 270, 480).encloses(UiMetrics.result_button_rect()))
	assert_true(UiMetrics.result_button_hit(_centre(UiMetrics.result_button_rect())))


func test_a_raised_card_clears_its_recycle_tab_and_the_banner_clears_the_hint_strip():
	for slot in range(2, 6):
		var raised := UiMetrics.slot_rect(slot)
		raised.position.y -= ConveyorPainter.RAISE
		assert_false(UiMetrics.recycle_tab_rect(slot).intersects(raised), "slot %d" % slot)
	var hint_strip := Rect2(0, UiMetrics.TRENCH.end.y - 14, 270, 14)
	assert_false(UiMetrics.confirm_rect().intersects(hint_strip))
