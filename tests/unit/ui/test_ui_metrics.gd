extends GutTest

const CANVAS := Rect2(0, 0, 270, 480)


func test_the_regions_stack_to_fill_the_portrait_canvas():
	assert_eq(UiMetrics.SIZE, Vector2i(270, 480))
	assert_eq(UiMetrics.TRENCH.position.y, 0.0, "no top HUD strip: the well starts at the top")
	assert_eq(UiMetrics.TRENCH.end.y, UiMetrics.TRAY.position.y)
	assert_eq(UiMetrics.TRAY.end.y, UiMetrics.CONVEYOR.position.y)
	assert_eq(UiMetrics.CONVEYOR.end.y, 480.0)


func test_the_conveyor_sits_in_the_bottom_thumb_zone():
	assert_gt(UiMetrics.CONVEYOR.position.y, 480.0 * 0.7)


func test_the_conveyor_is_about_a_quarter_of_the_column():
	assert_almost_eq(UiMetrics.CONVEYOR.size.y / 480.0, 0.25, 0.01)


func test_the_rails_flank_the_well_and_stand_clear_of_the_tray():
	assert_eq(UiMetrics.LEFT_RAIL.end.x, UiMetrics.TRENCH.position.x)
	assert_eq(UiMetrics.RIGHT_RAIL.position.x, UiMetrics.TRENCH.end.x)
	assert_eq(UiMetrics.RIGHT_RAIL.end.x, 270.0)
	assert_eq(UiMetrics.LEFT_RAIL.size.y, UiMetrics.TRENCH.size.y)
	assert_eq(UiMetrics.STAGE, UiMetrics.LEFT_RAIL.merge(UiMetrics.TRENCH).merge(UiMetrics.RIGHT_RAIL))


func test_every_interactive_control_is_at_least_a_finger_wide_and_tall():
	var rects := {"confirm": UiMetrics.confirm_rect(), "cancel": UiMetrics.cancel_rect(), "mode": UiMetrics.mode_button_rect(), "skip": UiMetrics.PROMPT_SKIP}
	for slot in range(1, 6):
		rects["slot %d" % slot] = UiMetrics.slot_rect(slot)
	for slot in [3, 4, 5]:
		rects["tab %d" % slot] = UiMetrics.flush_tab_rect(slot)
	for i in 3:
		rects["gadget %d" % i] = UiMetrics.gadget_rect(i)
		rects["loot %d" % i] = UiMetrics.loot_rect(i)
	for spend in [1, 2, 3]:
		rects["battery %d" % spend] = UiMetrics.battery_button_rect(spend)
	for name in rects:
		var rect: Rect2 = rects[name]
		assert_gte(rect.size.x, UiMetrics.MIN_TAP, "%s is wide enough" % name)
		assert_gte(rect.size.y, UiMetrics.MIN_TAP, "%s is tall enough" % name)


func test_five_slots_fit_across_the_conveyor_without_overlap():
	for slot in range(1, 6):
		var rect := UiMetrics.slot_rect(slot)
		assert_true(UiMetrics.CONVEYOR.encloses(rect), "slot %d" % slot)
		if slot < 5:
			assert_false(rect.intersects(UiMetrics.slot_rect(slot + 1)))
		assert_eq(UiMetrics.slot_at(rect.position + rect.size / 2.0), slot)
	assert_eq(UiMetrics.slot_at(Vector2(135, 50)), 0)


func test_slots_three_to_five_each_have_a_flush_tab_above_their_own_card():
	for slot in [3, 4, 5]:
		var tab := UiMetrics.flush_tab_rect(slot)
		assert_true(UiMetrics.CONVEYOR.encloses(tab), "slot %d" % slot)
		assert_true(tab.end.y <= UiMetrics.slot_rect(slot).position.y)
		assert_true(tab.position.x >= UiMetrics.slot_rect(slot).position.x - 4.0)
		assert_false(tab.intersects(UiMetrics.slot_rect(slot)))
		assert_eq(UiMetrics.flush_tab_at(tab.get_center()), slot)
		assert_true(UiMetrics.flush_tab_hit(tab.get_center()))


func test_the_flush_tabs_do_not_overlap_each_other_and_slots_one_and_two_have_none():
	for slot in [3, 4]:
		assert_false(UiMetrics.flush_tab_rect(slot).intersects(UiMetrics.flush_tab_rect(slot + 1)))
	assert_eq(UiMetrics.flush_tab_at(Vector2(30, UiMetrics.flush_tab_rect(3).get_center().y)), 0)
	assert_eq(UiMetrics.flush_tab_at(UiMetrics.slot_rect(4).get_center()), 0, "the card itself is not the tab")
	assert_false(UiMetrics.flush_tab_hit(UiMetrics.slot_rect(1).get_center()))


func test_rows_map_to_one_column_of_tiles():
	for row in [0, 3, 10]:
		var rect := UiMetrics.tile_rect(row, 0)
		assert_true(UiMetrics.TRENCH.encloses(rect), "row %d" % row)
		assert_eq(UiMetrics.row_at(rect.get_center(), 0), row)
	assert_eq(UiMetrics.row_at(Vector2(40, 100), 0), UiMetrics.row_at(Vector2(238, 100), 0), "any x in the well hits the row")
	assert_eq(UiMetrics.row_at(Vector2(10, 100), 0), -1, "a rail is not the trench")
	assert_eq(UiMetrics.row_at(Vector2(255, 100), 0), -1, "a rail is not the trench")
	assert_eq(UiMetrics.row_at(Vector2(100, UiMetrics.TRENCH.end.y - 4.0), 0), -1, "the preview strip is not a row")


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


func test_confirm_sits_on_the_conveyor_rail_clear_of_the_trench_the_flush_tab_and_the_lifted_card():
	var confirm := UiMetrics.confirm_rect()
	assert_true(UiMetrics.CONVEYOR.encloses(confirm))
	assert_false(confirm.intersects(UiMetrics.TRENCH))
	for slot in [3, 4, 5]:
		assert_false(confirm.merge(UiMetrics.cancel_rect()).intersects(UiMetrics.flush_tab_rect(slot)), "slot %d" % slot)
	var lifted := UiMetrics.slot_rect(3)
	lifted.position.y -= UiMetrics.CARD_LIFT
	assert_false(confirm.intersects(lifted))
	assert_true(UiMetrics.confirm_hit(UiMetrics.confirm_rect().get_center()))


func test_three_backpack_slots_stack_at_the_foot_of_the_left_rail():
	for i in 3:
		assert_true(UiMetrics.LEFT_RAIL.encloses(UiMetrics.loot_rect(i)))
		assert_eq(UiMetrics.loot_at(UiMetrics.loot_rect(i).get_center()), i)
		if i < 2:
			assert_false(UiMetrics.loot_rect(i).intersects(UiMetrics.loot_rect(i + 1)))
	assert_eq(UiMetrics.loot_at(Vector2(200, 20)), -1)
	assert_gt(UiMetrics.loot_rect(0).position.y, UiMetrics.drain_rect().end.y)


func test_the_oxygen_bar_is_tall_and_the_ledger_column_fills_the_right_rail():
	assert_gt(UiMetrics.o2_bar_rect().size.y, UiMetrics.o2_bar_rect().size.x * 8.0)
	assert_true(UiMetrics.LEFT_RAIL.encloses(UiMetrics.o2_bar_rect()))
	assert_true(UiMetrics.LEFT_RAIL.encloses(UiMetrics.dive_rect()))
	assert_true(UiMetrics.LEFT_RAIL.encloses(UiMetrics.o2_figure_rect()))
	assert_true(UiMetrics.LEFT_RAIL.encloses(UiMetrics.drain_rect()))
	assert_true(UiMetrics.RIGHT_RAIL.encloses(UiMetrics.ledger_column_rect()))
	assert_true(UiMetrics.RIGHT_RAIL.encloses(UiMetrics.ledger_figure_rect()))
	assert_lt(UiMetrics.ledger_figure_rect().end.y, UiMetrics.ledger_column_rect().position.y)
	assert_lt(UiMetrics.o2_bar_rect().end.y, UiMetrics.o2_figure_rect().position.y)


func test_continue_fits_the_canvas_and_answers_a_tap():
	assert_true(CANVAS.encloses(UiMetrics.continue_rect()))
	assert_true(UiMetrics.continue_hit(UiMetrics.continue_rect().get_center()))
	assert_false(UiMetrics.continue_hit(Vector2(2, 2)))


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
	for n in range(1, TutorialCampaign.LEVEL_COUNT + 1):
		var last_tile := UiMetrics.tile_rect(TutorialCampaign.trench(n).length(), 0)
		assert_true(UiMetrics.PROMPT.position.y > last_tile.end.y, "lesson %d" % n)
	assert_true(UiMetrics.TRENCH.encloses(UiMetrics.PROMPT))
	assert_true(UiMetrics.PROMPT.end.y <= UiMetrics.confirm_rect().position.y)
	assert_true(UiMetrics.PROMPT.encloses(UiMetrics.PROMPT_SKIP))
	assert_true(UiMetrics.prompt_hit(UiMetrics.PROMPT.position + Vector2(5, 5)))
	assert_false(UiMetrics.prompt_hit(Vector2(5, 5)))
	assert_true(UiMetrics.prompt_skip_hit(UiMetrics.PROMPT_SKIP.get_center()))
	assert_false(UiMetrics.prompt_skip_hit(UiMetrics.PROMPT.position + Vector2(5, 5)))


func test_spotlight_targets_are_inside_the_canvas():
	assert_true(UiMetrics.LEFT_RAIL.encloses(UiMetrics.o2_bar_rect()))
	for slot in range(1, 6):
		assert_true(CANVAS.encloses(UiMetrics.spotlight_slot_rect(slot)))
		assert_true(UiMetrics.spotlight_slot_rect(slot).encloses(UiMetrics.slot_rect(slot)))
	assert_true(CANVAS.encloses(UiMetrics.submarine_rect(0)))


func test_tile_rows_can_be_fractional_for_animation():
	var between := UiMetrics.tile_rect(2.5, 0)
	assert_eq(between.position.y, (UiMetrics.tile_rect(2, 0).position.y + UiMetrics.tile_rect(3, 0).position.y) / 2.0)


# --- lanes, tooltip and gadget tray ------------------------------------------------------

func test_lane_tiles_sit_side_by_side_inside_the_trench_and_the_centre_tile_spans_both():
	var left := UiMetrics.tile_rect(2, 0, TrenchLayout.LEFT)
	var right := UiMetrics.tile_rect(2, 0, TrenchLayout.RIGHT)
	var centre := UiMetrics.tile_rect(2, 0, TrenchLayout.CENTRE)
	assert_false(left.intersects(right))
	assert_true(centre.encloses(left.merge(right)) or centre.grow(1).encloses(left.merge(right)))
	assert_eq(left.position.y, centre.position.y)
	assert_lt(left.size.x, centre.size.x)
	assert_true(UiMetrics.TRENCH.encloses(left))
	assert_true(UiMetrics.TRENCH.encloses(right))


func test_a_tap_picks_the_column_by_which_side_of_the_centre_it_lands():
	assert_eq(UiMetrics.column_at(Vector2(70, 100)), TrenchLayout.LEFT)
	assert_eq(UiMetrics.column_at(Vector2(230, 100)), TrenchLayout.RIGHT)
	assert_eq(UiMetrics.column_at(UiMetrics.tile_rect(3, 0, TrenchLayout.LEFT).get_center()), TrenchLayout.LEFT)
	assert_eq(UiMetrics.column_at(UiMetrics.tile_rect(3, 0, TrenchLayout.RIGHT).get_center()), TrenchLayout.RIGHT)


func test_the_fork_spotlight_covers_both_lanes_for_every_row_of_the_fork():
	var rect := UiMetrics.fork_rect(1, 3, 0)
	for row in [1, 2, 3]:
		for column in [TrenchLayout.LEFT, TrenchLayout.RIGHT]:
			assert_true(rect.encloses(UiMetrics.tile_rect(row, 0, column)), "row %d" % row)
	assert_false(rect.encloses(UiMetrics.tile_rect(4, 0, TrenchLayout.LEFT)))


func test_the_hazard_tooltip_sits_under_a_level_four_sized_trench_above_the_confirm_banner():
	var last_tile := UiMetrics.tile_rect(TutorialCampaign.trench(4).length(), 0)
	assert_true(UiMetrics.TOOLTIP.position.y > last_tile.end.y)
	assert_true(UiMetrics.TOOLTIP.end.y <= UiMetrics.confirm_rect().position.y)
	assert_true(UiMetrics.TRENCH.encloses(UiMetrics.TOOLTIP))


func test_the_gadget_tray_spotlight_covers_all_three_gadget_slots_and_stays_in_the_tray():
	var tray := UiMetrics.gadget_tray_rect()
	for i in 3:
		assert_true(tray.encloses(UiMetrics.gadget_rect(i)))
	assert_true(UiMetrics.TRAY.grow(2).encloses(tray))
	assert_false(tray.intersects(UiMetrics.battery_button_rect(1)))


func test_the_cancel_button_sits_beside_confirm_without_overlapping_it():
	var cancel := UiMetrics.cancel_rect()
	assert_true(UiMetrics.CONVEYOR.encloses(cancel))
	assert_false(cancel.intersects(UiMetrics.confirm_rect()))
	assert_true(UiMetrics.cancel_hit(cancel.get_center()))
	assert_false(UiMetrics.cancel_hit(UiMetrics.confirm_rect().get_center()))
	assert_true(cancel.size.x >= 24.0 and cancel.size.y >= UiMetrics.MIN_TAP, "big enough for a thumb")


# --- salvage press and end-of-level buttons -------------------------------------------

func test_bench_rows_fit_above_the_tray_for_every_relic_count():
	for count in range(1, WorkbenchModel.MAX_ROWS + 1):
		var last := UiMetrics.bench_row_rect(count - 1, count)
		assert_lte(last.end.y, UiMetrics.BENCH_TRAY_TOP - 4.0, "%d relics" % count)
		assert_true(CANVAS.encloses(last))


func test_bench_rows_are_never_shorter_than_a_finger_target_allows_and_shrink_with_count():
	assert_eq(UiMetrics.bench_row_height(1), UiMetrics.BENCH_MAX_ROW)
	assert_eq(UiMetrics.bench_row_height(WorkbenchModel.MAX_ROWS), UiMetrics.BENCH_MIN_ROW)
	assert_gte(UiMetrics.bench_row_height(9), UiMetrics.bench_row_height(10))


func test_bank_and_melt_buttons_sit_side_by_side_inside_each_row_without_overlap():
	for count in [1, 3, 8, 14]:
		for i in count:
			var row := UiMetrics.bench_row_rect(i, count)
			var bank := UiMetrics.bench_bank_rect(i, count)
			var melt := UiMetrics.bench_melt_rect(i, count)
			assert_true(row.encloses(bank) and row.encloses(melt))
			assert_false(bank.intersects(melt))
			assert_eq(UiMetrics.bench_bank_at(bank.get_center(), count), i)
			assert_eq(UiMetrics.bench_melt_at(melt.get_center(), count), i)
			assert_eq(UiMetrics.bench_row_at(row.position + Vector2(4, 4), count), i)


func test_bench_tray_options_stack_without_overlap_between_the_rows_and_confirm():
	for k in 3:
		var rect := UiMetrics.bench_tray_rect(k)
		assert_true(CANVAS.encloses(rect))
		assert_eq(UiMetrics.bench_tray_at(rect.get_center()), k)
		assert_false(rect.intersects(UiMetrics.bench_confirm_rect()))
		if k < 2:
			assert_false(rect.intersects(UiMetrics.bench_tray_rect(k + 1)))
	assert_eq(UiMetrics.bench_tray_at(Vector2(2, 2)), -1)


func test_bank_all_sits_clear_of_the_rows():
	var rect := UiMetrics.bench_bank_all_rect()
	assert_lt(rect.end.y, UiMetrics.BENCH_ROWS_TOP)
	assert_true(CANVAS.encloses(rect))


func test_two_result_buttons_stack_and_one_stays_where_it_was():
	assert_eq(UiMetrics.result_button_rect(), Rect2(55, 380, 160, 34))
	var retry := UiMetrics.result_button_rect(0, 2)
	var next := UiMetrics.result_button_rect(1, 2)
	assert_false(retry.intersects(next))
	assert_true(CANVAS.encloses(next))
	assert_eq(UiMetrics.result_button_at(retry.get_center(), 2), 0)
	assert_eq(UiMetrics.result_button_at(next.get_center(), 2), 1)
	assert_eq(UiMetrics.result_button_at(Vector2(2, 2), 2), -1)
	assert_true(UiMetrics.result_button_hit(UiMetrics.result_button_rect().get_center()))


func test_each_conveyor_slot_sits_in_its_own_rack_bay():
	for slot in range(1, 6):
		var bay := ConveyorPainter.bay_rect(slot)
		assert_true(bay.encloses(UiMetrics.slot_rect(slot)), "bay %d holds its card" % slot)
		assert_true(UiMetrics.CONVEYOR.encloses(bay), "bay %d is on the conveyor" % slot)
		if slot < 5:
			assert_false(bay.intersects(ConveyorPainter.bay_rect(slot + 1)), "bay %d does not touch bay %d" % [slot, slot + 1])
