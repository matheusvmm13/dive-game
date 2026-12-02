extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS

var _changes := 0


func _planner(spec: String = "..............", depth: int = 0) -> TurnPlanner:
	var planner := TurnPlanner.new(Factory.dive(spec, depth))
	_changes = 0
	planner.changed.connect(func() -> void: _changes += 1)
	return planner


func _depths(planner: TurnPlanner) -> Array:
	return planner.destinations().map(func(d: TurnPlanner.Destination) -> int: return d.depth)


# --- selection --------------------------------------------------------------------

func test_tapping_a_card_selects_it_and_announces_the_change():
	var planner := _planner()
	assert_null(planner.tap_card(5))
	assert_eq([planner.slot, planner.selected_card_id(), planner.has_selection()], [5, PROPS, true])
	assert_gt(_changes, 0)


func test_tapping_a_targeted_card_again_deselects_it():
	var planner := _planner()
	planner.tap_card(5)
	planner.tap_card(5)
	assert_false(planner.has_selection())


func test_tapping_a_non_targeted_card_again_confirms_it():
	var planner := _planner("..............", 3)
	planner.dive.o2 = 10
	planner.tap_card(2)
	var report := planner.tap_card(2)
	assert_not_null(report)
	assert_true(report.legal)
	assert_eq(planner.dive.o2, 10 + 2 - 1)
	assert_false(planner.has_selection(), "the selection clears after a committed play")


func test_a_refused_confirm_keeps_the_selection_and_the_dive():
	var planner := _planner("..............", 0)
	planner.tap_card(3) # Salvage at the submarine
	assert_false(planner.is_confirmable())
	var report := planner.confirm()
	assert_false(report.legal)
	assert_true(planner.has_selection())
	assert_eq(planner.dive.turn_number, 0)


func test_the_planner_remembers_the_last_play_for_feedback():
	var planner := _planner("..............", 4)
	planner.tap_card(5)
	planner.tap_destination(planner.destinations().filter(func(d): return d.depth == 6)[0])
	assert_eq(planner.last_action.kind, TurnAction.Kind.PROPELLERS)
	assert_eq(planner.last_depth_before, 4)


func test_ghost_slots_are_the_cards_that_slide_right():
	var planner := _planner()
	assert_eq(planner.ghost_slots(), [] as Array[int])
	planner.tap_card(4)
	assert_eq(planner.ghost_slots(), [1, 2, 3] as Array[int])


# --- Propellers and Tow destinations -------------------------------------------------------

func test_propellers_offer_every_tile_in_range_each_with_a_preview():
	var planner := _planner("..............", 0)
	planner.tap_card(5)
	assert_eq(_depths(planner), [1, 2, 3, 4, 5])
	var farthest := planner.destinations()[4]
	assert_eq(farthest.report.depth, 5)
	assert_false(farthest.is_submarine)


func test_propellers_reach_back_up_to_the_submarine():
	var planner := _planner("..............", 3)
	planner.tap_card(5)
	assert_true(_depths(planner).has(0))
	assert_true(planner.destinations().filter(func(d): return d.is_submarine).size() == 1)


func test_destinations_cost_the_coral_smash():
	var planner := _planner("..c...........", 0)
	planner.tap_card(5)
	assert_eq(_depths(planner), [1, 2, 3, 4], "five movement points, one spent on the coral")
	var past_coral: TurnPlanner.Destination = planner.destinations().filter(func(d): return d.depth == 4)[0]
	assert_eq(past_coral.action.spaces, 5)


func test_a_lone_movement_point_can_still_smash_coral():
	var planner := _planner("..c...........", 2)
	planner.dive.conveyor.slots = [PROPS, TOW, REB, SALV, SONAR] as Array[String]
	planner.tap_card(1)
	var found := planner.destinations().filter(func(d): return d.depth == 3)
	assert_eq(found.size(), 1)
	assert_true(found[0].smash_only)
	var report := planner.tap_destination(found[0])
	assert_true(report.legal)
	assert_eq(planner.dive.depth, 2, "the diver did not move")
	assert_false(planner.dive.trench.tile_at(3).has_coral)


func test_weight_shrinks_the_level_one_range():
	var planner := _planner("..............", 0)
	planner.dive.set_carried(Factory.loot(2))
	planner.tap_card(5)
	assert_eq(_depths(planner), [1, 2, 3])


func test_batteries_extend_the_range():
	var planner := _planner("..............", 0)
	planner.dive.conveyor.power_cells = 2
	planner.tap_card(5)
	planner.set_power_cells(2)
	assert_eq(_depths(planner).back(), 7)


func test_tow_cable_only_offers_tiles_above():
	var planner := _planner("..............", 6)
	planner.dive.conveyor.slots = [TOW, REB, SALV, SONAR, PROPS] as Array[String]
	planner.tap_card(1)
	assert_eq(_depths(planner), [5])
	planner.tap_card(1)
	planner.dive.conveyor.slots = [REB, SALV, SONAR, PROPS, TOW] as Array[String]
	planner.tap_card(5)
	assert_eq(_depths(planner), [1, 2, 3, 4, 5], "strength 5 pulls five tiles up")


func test_a_previewed_blackout_is_marked_fatal():
	var planner := _planner("..............", 0)
	planner.dive.o2 = 2
	planner.dive.set_carried(Factory.loot(2))
	planner.tap_card(5)
	var fatal := planner.destinations().filter(func(d): return d.highlight == PreviewHighlights.FATAL)
	assert_gt(fatal.size(), 0)


func test_tapping_a_destination_commits_and_clears():
	var planner := _planner("..............", 0)
	planner.tap_card(5)
	var report := planner.tap_destination(planner.destinations()[2])
	assert_true(report.legal)
	assert_eq(planner.dive.depth, 3)
	assert_false(planner.has_selection())


# --- power_cells and flush ---------------------------------------------------------------------

func test_batteries_are_limited_to_what_is_held():
	var planner := _planner()
	planner.dive.conveyor.power_cells = 2
	planner.tap_card(2)
	planner.set_power_cells(3)
	assert_eq(planner.power_cells, 2)
	planner.set_power_cells(-1)
	assert_eq(planner.power_cells, 0)


func test_flush_selects_slot_five_and_a_second_tap_confirms():
	var planner := _planner("..............", 3)
	assert_null(planner.tap_flush())
	assert_true(planner.flushing)
	assert_eq(planner.slot, 5)
	assert_true(planner.is_confirmable())
	assert_false(planner.is_targeted())
	var report := planner.tap_flush()
	assert_true(report.legal)
	assert_eq(planner.dive.conveyor.power_cells, 1)
	assert_eq(planner.dive.conveyor.slots[0], PROPS)


func test_a_flush_spends_no_batteries():
	var planner := _planner()
	planner.dive.conveyor.power_cells = 2
	planner.tap_flush()
	planner.set_power_cells(2)
	assert_eq(planner.power_cells, 0)


func test_selecting_a_card_after_a_flush_leaves_flush_mode():
	var planner := _planner()
	planner.tap_flush()
	planner.tap_card(2)
	assert_false(planner.flushing)
	assert_eq(planner.selected_card_id(), REB)


# --- Salvage ---------------------------------------------------------------------------------

func test_salvage_picks_up_by_default():
	var planner := _planner("..3....", 3)
	planner.tap_card(3)
	assert_false(planner.salvage_drop)
	assert_true(planner.is_confirmable(), "strength 3 lifts a 3-dot treasure")
	planner.tap_card(3)
	assert_eq(planner.dive.carried.size(), 1)


func test_salvage_pickup_is_refused_when_the_treasure_is_too_deep_for_the_slot():
	var planner := _planner("..5....", 3)
	planner.tap_card(3)
	assert_false(planner.is_confirmable())


func test_the_mode_button_switches_salvage_to_dropping_the_cheapest_loot():
	var planner := _planner("....", 2)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 9), Treasure.of_dots(1, 2), Treasure.of_dots(2, 5)]
	planner.dive.set_carried(loot)
	planner.dive.o2 = 10
	planner.tap_card(3)
	planner.toggle_salvage_mode()
	assert_true(planner.salvage_drop)
	assert_eq(planner.drop_target(), 1, "the 2-point treasure is the cheapest")
	assert_true(planner.is_confirmable())
	planner.tap_card(3)
	assert_eq(planner.dive.carried.size(), 2)
	assert_eq(planner.dive.trench.tile_at(2).treasures[0].points, 2)


func test_tapping_a_carried_treasure_chooses_what_a_drop_gives_up():
	var planner := _planner("....", 2)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 9), Treasure.of_dots(1, 2)]
	planner.dive.set_carried(loot)
	planner.tap_card(3)
	assert_false(planner.tap_treasure(0), "not dropping yet: nothing to choose")
	planner.toggle_salvage_mode()
	assert_true(planner.tap_treasure(0))
	assert_eq(planner.drop_target(), 0)
	assert_false(planner.tap_treasure(5))


# --- gadgets ------------------------------------------------------------------------------------

func test_arming_a_gadget_reports_what_it_needs():
	var planner := _planner()
	for id in [Gadgets.CONVEYOR_CLUTCH, Gadgets.HYDRO_ANCHOR, Gadgets.BALLAST_BALLOON]:
		planner.dive.run.hand.add(id)
	assert_eq(planner.toggle_gadget(Gadgets.CONVEYOR_CLUTCH), TurnPlanner.NEED_SLOT)
	assert_eq(planner.toggle_gadget(Gadgets.HYDRO_ANCHOR), TurnPlanner.NEED_TILE)
	assert_eq(planner.toggle_gadget(Gadgets.BALLAST_BALLOON), TurnPlanner.NEED_TREASURE)
	planner.toggle_gadget(Gadgets.BALLAST_BALLOON)
	assert_eq(planner.gadget_id, "", "tapping it again disarms")


func test_a_gadget_not_in_the_hand_cannot_be_armed():
	var planner := _planner()
	planner.toggle_gadget(Gadgets.REVERSE_GEAR)
	assert_eq(planner.gadget_id, "")


func test_a_ready_gadget_rewrites_the_displayed_conveyor_and_rides_with_the_play():
	var planner := _planner("..............", 3)
	planner.dive.run.hand.add(Gadgets.REVERSE_GEAR)
	planner.toggle_gadget(Gadgets.REVERSE_GEAR)
	assert_eq(planner.display_slots(), [PROPS, REB, SALV, SONAR, TOW] as Array[String])
	planner.tap_card(1)
	var report := planner.tap_destination(planner.destinations()[0])
	assert_true(report.legal, report.reason)
	assert_false(planner.dive.run.hand.has(Gadgets.REVERSE_GEAR))


func test_the_clutch_waits_for_a_slot_tap_before_a_card_is_selected():
	var planner := _planner()
	planner.dive.run.hand.add(Gadgets.CONVEYOR_CLUTCH)
	planner.toggle_gadget(Gadgets.CONVEYOR_CLUTCH)
	assert_false(planner.gadget_ready())
	assert_null(planner.tap_card(1))
	assert_false(planner.has_selection(), "the tap named the target")
	assert_true(planner.gadget_ready())
	assert_eq(planner.display_slots(), [REB, SALV, TOW, SONAR, PROPS] as Array[String])


func test_tile_gadgets_take_the_tapped_tile_by_depth():
	var planner := _planner("....>.........", 3)
	planner.dive.run.hand.add(Gadgets.HYDRO_ANCHOR)
	planner.toggle_gadget(Gadgets.HYDRO_ANCHOR)
	assert_false(planner.tap_tile(0))
	assert_false(planner.tap_tile(99))
	assert_true(planner.tap_tile(5))
	assert_true(planner.gadget_ready())
	planner.tap_card(2)
	assert_not_null(planner.tap_card(2))
	assert_eq(planner.dive.trench.tile_at(5).current_dir, Direction.UP)


func test_treasure_gadgets_take_the_tapped_loot():
	var planner := _planner()
	planner.dive.set_carried(Factory.loot(2))
	planner.dive.run.hand.add(Gadgets.BALLAST_BALLOON)
	planner.toggle_gadget(Gadgets.BALLAST_BALLOON)
	assert_true(planner.tap_treasure(1))
	assert_true(planner.gadget_ready())


func test_destinations_wait_until_an_armed_gadget_is_ready():
	var planner := _planner()
	planner.dive.run.hand.add(Gadgets.HYDRO_ANCHOR)
	planner.toggle_gadget(Gadgets.HYDRO_ANCHOR)
	planner.tap_card(5)
	assert_eq(planner.destinations().size(), 0)


func test_clear_drops_everything():
	var planner := _planner()
	planner.dive.conveyor.power_cells = 1
	planner.dive.run.hand.add(Gadgets.REVERSE_GEAR)
	planner.tap_card(2)
	planner.set_power_cells(1)
	planner.toggle_gadget(Gadgets.REVERSE_GEAR)
	planner.clear()
	assert_eq([planner.slot, planner.power_cells, planner.gadget_id, planner.flushing], [0, 0, "", false])


# --- a three-card belt ---------------------------------------------------------------

func test_a_short_belt_ignores_taps_on_slots_it_does_not_have():
	var planner := _planner()
	planner.dive.conveyor.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	assert_null(planner.tap_card(4))
	assert_null(planner.tap_card(5))
	assert_false(planner.has_selection())
	assert_null(planner.tap_flush())
	assert_false(planner.has_selection())
	planner.tap_card(3)
	assert_eq(planner.selected_card_id(), PROPS)


# --- forks ----------------------------------------------------------------------------

func _fork_planner(depth: int = 0) -> TurnPlanner:
	var left: Array[TrenchTile] = [TrenchTile.sand(), TrenchTile.sand()]
	var right: Array[TrenchTile] = [TrenchTile.mystery(Treasure.of_dots(2, 5)), TrenchTile.mystery(Treasure.of_dots(3, 8)), TrenchTile.mystery(Treasure.of_dots(1, 3))]
	var graph := TrenchGraph.new()
	graph.add_fork(left, right)
	graph.add(TrenchTile.sand())
	graph.add(TrenchTile.sand())
	var resolver := TurnResolver.new()
	resolver.set_trench(graph)
	resolver.start_dive()
	resolver.depth = depth
	resolver.begin_turn()
	var planner := TurnPlanner.new(resolver)
	return planner


func _at(planner: TurnPlanner, depth: int, column: int) -> TurnPlanner.Destination:
	var found := planner.destinations().filter(func(d: TurnPlanner.Destination) -> bool: return d.depth == depth and d.column == column)
	return found[0] if not found.is_empty() else null


func test_both_lanes_of_a_fork_are_offered_as_separate_destinations():
	var planner := _fork_planner()
	planner.tap_card(5)
	assert_not_null(_at(planner, 2, TrenchLayout.LEFT))
	assert_not_null(_at(planner, 2, TrenchLayout.RIGHT))
	assert_null(_at(planner, 2, TrenchLayout.CENTRE))
	assert_not_null(_at(planner, 3, TrenchLayout.RIGHT))
	assert_eq(planner.destinations().filter(func(d): return d.depth == 1 and d.column == TrenchLayout.LEFT).size(), 1)


func test_the_lane_in_use_needs_no_switch_and_the_other_one_carries_it():
	var planner := _fork_planner()
	planner.tap_card(5)
	assert_eq(_at(planner, 2, TrenchLayout.LEFT).action.fork_index, -1)
	var right := _at(planner, 2, TrenchLayout.RIGHT)
	assert_eq([right.action.fork_index, right.action.fork_lane], [0, 1])
	assert_eq(right.tile.highest_dots(), 3, "the second right-lane tile is deeper")


func test_tapping_a_right_lane_destination_takes_that_lane():
	var planner := _fork_planner()
	planner.tap_card(5)
	var report := planner.tap_destination(_at(planner, 3, TrenchLayout.RIGHT))
	assert_true(report.legal, report.reason)
	assert_eq(planner.dive.trench.forks()[0].chosen, 1)
	assert_eq(planner.dive.depth, 3)
	assert_eq(planner.dive.current_tile().highest_dots(), 1)


func test_once_inside_a_lane_the_other_lane_is_no_longer_offered():
	var planner := _fork_planner()
	planner.tap_card(5)
	planner.tap_destination(_at(planner, 1, TrenchLayout.RIGHT))
	planner.dive.conveyor.slots = [ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR, ConveyorState.ID_TOW, ConveyorState.ID_PROPELLERS] as Array[String]
	planner.tap_card(5)
	assert_null(_at(planner, 2, TrenchLayout.LEFT))
	assert_not_null(_at(planner, 2, TrenchLayout.RIGHT))


func test_the_suffix_after_a_fork_follows_the_lane_in_use():
	var planner := _fork_planner()
	planner.tap_card(5)
	assert_not_null(_at(planner, 3, TrenchLayout.CENTRE), "left lane is two tiles, so the suffix starts at depth 3")
	assert_not_null(_at(planner, 3, TrenchLayout.RIGHT), "while depth 3 in the right lane is its last tile")
	assert_null(_at(planner, 5, TrenchLayout.CENTRE), "five points reach depth 4 on this route, which ends there")


func test_destinations_remember_the_coral_they_smash_and_the_tile_they_land_on():
	var planner := _planner("..c...........", 0)
	planner.tap_card(5)
	var past: TurnPlanner.Destination = planner.destinations().filter(func(d): return d.depth == 4)[0]
	assert_eq(past.smashed, [3] as Array[int])
	assert_true(past.tile.is_empty_sand())
	var plain: TurnPlanner.Destination = planner.destinations().filter(func(d): return d.depth == 1)[0]
	assert_eq(plain.smashed.size(), 0)
	assert_eq(plain.column, TrenchLayout.CENTRE)


func test_destinations_carry_the_row_they_are_drawn_on():
	var planner := _fork_planner()
	planner.tap_card(5)
	var suffix := planner.destinations().filter(func(d: TurnPlanner.Destination) -> bool: return d.depth == 3 and d.column == TrenchLayout.CENTRE)
	assert_eq(suffix[0].row, 4, "the suffix starts below the three-row right lane")
	assert_eq(_at(planner, 2, TrenchLayout.RIGHT).row, 2)


# --- preview first, commit second ---------------------------------------------------------

func test_the_first_tap_on_a_tile_only_previews_it():
	var planner := _planner("..............", 0)
	planner.tap_card(5)
	var target: TurnPlanner.Destination = planner.destinations().filter(func(d): return d.depth == 3)[0]
	assert_null(planner.focus)
	planner.focus_destination(target)
	assert_true(planner.is_focus(target))
	assert_eq(planner.dive.depth, 0, "nothing moved")
	assert_true(planner.is_confirmable())
	assert_eq(planner.preview().depth, 3, "the preview is that tile's report")


func test_focus_is_matched_by_tile_not_by_object():
	var planner := _planner("..............", 0)
	planner.tap_card(5)
	planner.focus_destination(planner.destinations().filter(func(d): return d.depth == 3)[0])
	var again: TurnPlanner.Destination = planner.destinations().filter(func(d): return d.depth == 3)[0]
	assert_true(planner.is_focus(again))
	assert_false(planner.is_focus(planner.destinations().filter(func(d): return d.depth == 2)[0]))


func test_confirm_commits_the_focused_tile():
	var planner := _planner("..............", 0)
	planner.tap_card(5)
	planner.focus_destination(planner.destinations().filter(func(d): return d.depth == 4)[0])
	var report := planner.confirm()
	assert_true(report.legal)
	assert_eq(planner.dive.depth, 4)
	assert_false(planner.has_selection())
	assert_null(planner.focus)


func test_without_a_focused_tile_a_moving_card_is_not_confirmable():
	var planner := _planner("..............", 0)
	planner.tap_card(5)
	assert_false(planner.is_confirmable())
	assert_null(planner.preview())


func test_focus_is_dropped_whenever_the_selection_changes():
	var planner := _planner("..............", 0)
	planner.dive.conveyor.power_cells = 1
	planner.tap_card(5)
	planner.focus_destination(planner.destinations()[0])
	planner.set_power_cells(1)
	assert_null(planner.focus, "its action would have the wrong strength")
	planner.focus_destination(planner.destinations()[0])
	planner.tap_card(5)
	assert_null(planner.focus)
	planner.tap_card(5)
	planner.focus_destination(planner.destinations()[0])
	planner.clear()
	assert_null(planner.focus)


func test_cancel_is_just_clear():
	var planner := _planner()
	planner.tap_card(2)
	planner.clear()
	assert_false(planner.has_selection())


func test_the_cards_that_slide_right_show_their_new_strength():
	var planner := _planner()
	assert_eq(planner.shift_preview(), [] as Array[Vector2i])
	planner.tap_card(4)
	assert_eq(planner.shift_preview(), [Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4)] as Array[Vector2i])
	planner.tap_card(5)
	planner.clear()
	planner.tap_flush()
	assert_eq(planner.shift_preview(), [Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5)] as Array[Vector2i], "a flush shifts the belt too")


# --- soft-cycle flush on slots 3-5 ----------------------------------------------------------

func test_flush_can_be_chosen_from_slots_three_four_and_five():
	for slot in [3, 4, 5]:
		var planner := _planner()
		assert_null(planner.tap_flush(slot))
		assert_true(planner.flushing)
		assert_eq(planner.slot, slot)
		assert_true(planner.is_confirmable())


func test_slots_one_and_two_cannot_be_flush_selected():
	var planner := _planner()
	assert_null(planner.tap_flush(1))
	assert_null(planner.tap_flush(2))
	assert_false(planner.has_selection())
	assert_false(planner.flushing)


func test_a_cycle_flush_confirms_on_the_second_tap_without_a_battery():
	var planner := _planner("..............", 3)
	planner.tap_flush(4)
	var report := planner.tap_flush(4)
	assert_true(report.legal)
	assert_eq(planner.dive.conveyor.power_cells, 0)
	assert_eq(planner.dive.conveyor.slots[0], SONAR)


func test_choosing_another_flush_slot_moves_the_selection_instead_of_confirming():
	var planner := _planner()
	planner.tap_flush(4)
	assert_null(planner.tap_flush(3))
	assert_eq(planner.slot, 3)
	assert_eq(planner.dive.turn_number, 0)


func test_the_cards_left_of_a_cycled_slot_show_their_growth():
	var planner := _planner()
	planner.tap_flush(3)
	assert_eq(planner.shift_preview(), [Vector2i(1, 2), Vector2i(2, 3)] as Array[Vector2i])


func test_a_short_belt_flushes_only_its_own_slots():
	var planner := _planner()
	planner.dive.conveyor.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER_SONAR)
	assert_null(planner.tap_flush(5))
	assert_false(planner.has_selection())
	planner.tap_flush(4)
	assert_eq(planner.slot, 4)


func _seeded_play(planner: TurnPlanner, rng: RandomNumberGenerator) -> TurnReport:
	var preview: TurnReport = null
	var slot := rng.randi_range(1, ConveyorState.DEFAULT_ORDER.size())
	if slot >= 3 and rng.randf() < 0.3:
		planner.tap_flush(slot)
	else:
		planner.tap_card(slot)
		planner.set_power_cells(rng.randi_range(0, planner.dive.conveyor.power_cells))
		if planner.is_targeted():
			var options := planner.destinations()
			if not options.is_empty():
				planner.focus_destination(options[rng.randi_range(0, options.size() - 1)])
	if not planner.is_confirmable():
		planner.clear()
		return null
	preview = planner.preview()
	var report := planner.confirm()
	report.set_meta("preview", preview)
	return report


func test_req_ui_003_preview_equals_real_turn_over_seeds():
	var compared := 0
	for seed_value in 50:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var dive := TurnResolver.new()
		dive.set_trench(TrenchGenerator.generate(seed_value))
		dive.start_dive()
		dive.begin_turn()
		var planner := TurnPlanner.new(dive)
		for _turn in 12:
			if dive.is_over():
				break
			var report := _seeded_play(planner, rng)
			if report == null:
				continue
			var preview: TurnReport = report.get_meta("preview")
			var label := "seed %d turn %d" % [seed_value, compared]
			assert_true(report.legal, label)
			assert_eq(
				[report.depth, report.o2, report.outcome, report.power_cells, report.revealed_count, report.o2_drain],
				[preview.depth, preview.o2, preview.outcome, preview.power_cells, preview.revealed_count, preview.o2_drain],
				label)
			assert_eq([dive.depth, dive.o2, dive.conveyor.slot_names()], [preview.after.depth, preview.after.o2, preview.after.conveyor.slot_names()], label)
			compared += 1
	assert_gt(compared, 50, "enough turns were compared")
