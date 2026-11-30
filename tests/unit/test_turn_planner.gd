extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


func _planner(graph: TrenchGraph = null, depth: int = 5) -> TurnPlanner:
	return TurnPlanner.new(Factory.resolver_on(graph if graph != null else Factory.straight(24), depth))


func _depths(destinations: Array[TurnPlanner.Destination]) -> Array:
	var depths := []
	for d in destinations:
		depths.append(d.depth)
	depths.sort()
	return depths


# --- selecting and confirming cards ------------------------------------------

func test_tapping_a_card_selects_and_previews_without_touching_the_dive():
	var p := _planner()
	var before := Factory.fingerprint(p.dive)
	assert_null(p.tap_card(2))
	assert_eq(p.slot, 2)
	assert_eq(p.selected_card_id(), REB)
	assert_true(p.preview().legal)
	assert_eq(Factory.fingerprint(p.dive), before)


func test_tapping_the_selected_non_targeted_card_again_confirms_it():
	var p := _planner()
	p.dive.o2 = 10
	p.tap_card(2)
	var report := p.tap_card(2)
	assert_not_null(report)
	assert_true(report.legal)
	assert_eq(p.dive.o2, 12 - 1, "Rebreather +2 then the drain of 1")
	assert_eq(p.dive.conveyor.slots[0], REB)
	assert_false(p.has_selection())


func test_tapping_another_card_moves_the_selection():
	var p := _planner()
	p.tap_card(2)
	assert_null(p.tap_card(4))
	assert_eq(p.selected_card_id(), SONAR)


func test_tapping_a_targeted_card_twice_deselects_it():
	var p := _planner()
	p.tap_card(5)
	assert_true(p.is_targeted())
	assert_null(p.tap_card(5))
	assert_false(p.has_selection())


func test_confirming_an_illegal_play_reports_why_and_changes_nothing():
	var p := _planner()
	p.tap_card(3) # Salvage with nothing underfoot
	assert_false(p.preview().legal)
	assert_false(p.is_confirmable())
	var before := Factory.fingerprint(p.dive)
	var report := p.tap_card(3)
	assert_false(report.legal)
	assert_eq(Factory.fingerprint(p.dive), before)


func test_clear_drops_every_pending_choice():
	var p := _planner()
	p.dive.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	p.tap_card(2)
	p.set_batteries(2)
	p.toggle_gadget(Gadgets.SPARE_O2_CANISTER)
	p.clear()
	assert_false(p.has_selection())
	assert_eq(p.batteries, 0)
	assert_eq(p.gadget_id, "")


func test_ghost_arrows_show_which_slots_shift_right():
	var p := _planner()
	p.tap_card(4)
	assert_eq(p.ghost_slots(), [1, 2, 3] as Array[int])
	p.tap_card(1)
	assert_eq(p.ghost_slots(), [] as Array[int])


# --- targeted cards: destinations ----------------------------------------------

func test_propellers_offers_every_reachable_row_in_both_directions():
	var p := _planner()
	p.tap_card(5)
	var destinations := p.destinations()
	assert_eq(_depths(destinations), [0, 1, 2, 3, 4, 6, 7, 8, 9, 10])
	var home: TurnPlanner.Destination = destinations.filter(func(d): return d.depth == 0)[0]
	assert_true(home.is_submarine)
	assert_eq(home.report.outcome, TurnResolver.OUTCOME_EXTRACTED)


func test_destinations_carry_the_preview_highlight():
	var p := _planner()
	p.dive.o2 = 6
	p.tap_card(5)
	for d in p.destinations():
		if not d.is_submarine:
			assert_eq(d.highlight, PreviewHighlights.DANGER, "6 O2 minus a drain of 1 leaves 5")
	p.dive.o2 = 1
	for d in p.destinations():
		if not d.is_submarine:
			assert_eq(d.highlight, PreviewHighlights.FATAL)


func test_tapping_a_destination_executes_the_move():
	var p := _planner()
	p.tap_card(5)
	var target: TurnPlanner.Destination = p.destinations().filter(func(d): return d.depth == 8)[0]
	var report := p.tap_destination(target)
	assert_true(report.legal)
	assert_eq(p.dive.depth, 8)
	assert_false(p.has_selection())


func test_batteries_stretch_the_range_and_are_clamped_to_two():
	var p := _planner()
	p.dive.conveyor.batteries = 5
	p.tap_card(5)
	p.set_batteries(2)
	assert_eq(_depths(p.destinations()).max(), 12, "S=7 reaches seven rows down")
	p.set_batteries(9)
	assert_eq(p.batteries, 2)
	p.set_batteries(-3)
	assert_eq(p.batteries, 0)


func test_tow_cable_only_offers_upward_rows():
	var p := _planner()
	p.tap_card(1)
	assert_eq(p.selected_card_id(), TOW)
	assert_eq(_depths(p.destinations()), [4], "S=1 ascends one row")
	p.set_batteries(2)
	p.dive.conveyor.batteries = 2
	assert_eq(_depths(p.destinations()), [3, 4], "S=3 ascends two rows")


func test_targeted_previews_do_not_touch_the_dive():
	var p := _planner()
	p.tap_card(5)
	var before := Factory.fingerprint(p.dive)
	p.destinations()
	assert_eq(Factory.fingerprint(p.dive), before)


# --- recycle -------------------------------------------------------------------

func test_recycle_previews_then_confirms_on_the_second_tap():
	var p := _planner()
	assert_null(p.tap_recycle(4))
	assert_true(p.recycling)
	assert_true(p.preview().legal)
	assert_eq(p.preview().batteries, 1)
	var report := p.tap_recycle(4)
	assert_true(report.legal)
	assert_eq(p.dive.conveyor.batteries, 1)
	assert_eq(p.dive.conveyor.slots[0], SONAR)


func test_slot_one_cannot_be_recycled():
	var p := _planner()
	assert_null(p.tap_recycle(1))
	assert_false(p.has_selection())


# --- the submarine lock ----------------------------------------------------------

func test_at_the_submarine_only_a_descent_is_offered():
	var p := _planner(null, 0)
	p.tap_card(2)
	assert_false(p.preview().legal)
	assert_eq(p.preview().reason, TurnReport.REASON_SUBMARINE_LOCK)
	p.tap_card(5)
	var depths := _depths(p.destinations())
	assert_eq(depths, [1, 2, 3, 4, 5])


# --- gadgets ---------------------------------------------------------------------

func test_an_armed_gadget_is_part_of_the_preview_and_the_confirmed_turn():
	var p := _planner()
	p.dive.o2 = 8
	p.dive.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	assert_eq(p.toggle_gadget(Gadgets.SPARE_O2_CANISTER), TurnPlanner.NEED_NOTHING)
	p.tap_card(2)
	assert_eq(p.preview().o2, 8 + 5 + 2 - 1, "canister +5, Rebreather +2, drain 1")
	var report := p.tap_card(2)
	assert_true(report.legal)
	assert_false(p.dive.run.hand.has(Gadgets.SPARE_O2_CANISTER))
	assert_eq(p.gadget_id, "", "armed gadget is cleared once used")


func test_arming_the_same_gadget_again_disarms_it():
	var p := _planner()
	p.dive.run.hand.add(Gadgets.REVERSE_GEAR)
	p.toggle_gadget(Gadgets.REVERSE_GEAR)
	assert_eq(p.gadget_id, Gadgets.REVERSE_GEAR)
	p.toggle_gadget(Gadgets.REVERSE_GEAR)
	assert_eq(p.gadget_id, "")


func test_a_gadget_not_in_hand_cannot_be_armed():
	var p := _planner()
	p.toggle_gadget(Gadgets.REVERSE_GEAR)
	assert_eq(p.gadget_id, "")


func test_a_slot_gadget_waits_for_its_target_and_shows_the_rearranged_conveyor():
	var p := _planner()
	p.dive.run.hand.add(Gadgets.CONVEYOR_CLUTCH)
	assert_eq(p.toggle_gadget(Gadgets.CONVEYOR_CLUTCH), TurnPlanner.NEED_SLOT)
	assert_false(p.gadget_ready())
	assert_null(p.tap_card(3), "the tap names the clutch target, it does not select a card")
	assert_eq(p.gadget_slot, 3)
	assert_true(p.gadget_ready())
	assert_eq(p.display_slots(), [TOW, REB, SONAR, PROPS, SALV] as Array[String])
	assert_false(p.has_selection())


func test_reverse_gear_rearranges_the_displayed_conveyor_at_once():
	var p := _planner()
	p.dive.run.hand.add(Gadgets.REVERSE_GEAR)
	p.toggle_gadget(Gadgets.REVERSE_GEAR)
	assert_eq(p.display_slots(), [PROPS, REB, SALV, SONAR, TOW] as Array[String])
	p.clear()
	assert_eq(p.display_slots(), ConveyorState.DEFAULT_ORDER)


func test_a_tile_gadget_takes_its_target_from_a_tile_tap():
	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.with_treasure(Treasure.of_tier(4, 24)) if d == 6 else TrenchTile.plain())
	var p := _planner(g, 5)
	p.dive.run.hand.add(Gadgets.MAGNETIC_GRAPPLE)
	assert_eq(p.toggle_gadget(Gadgets.MAGNETIC_GRAPPLE), TurnPlanner.NEED_TILE)
	assert_true(p.tap_tile(g.tile_index(g.tile_at(6, []))))
	assert_true(p.gadget_ready())
	p.tap_card(2)
	var report := p.tap_card(2)
	assert_true(report.legal, report.reason)
	assert_eq(p.dive.carried.size(), 1)


func test_a_treasure_gadget_takes_its_target_from_a_carried_treasure_tap():
	var p := _planner()
	p.dive.set_carried([Treasure.of_tier(4, 22)] as Array[Treasure])
	p.dive.run.hand.add(Gadgets.BALLAST_BALLOON)
	assert_eq(p.toggle_gadget(Gadgets.BALLAST_BALLOON), TurnPlanner.NEED_TREASURE)
	assert_true(p.tap_treasure(0))
	assert_false(p.tap_treasure(5), "no such carried treasure")
	p.tap_card(2)
	assert_true(p.tap_card(2).legal)
	assert_eq(p.dive.total_weight(), 0)


func test_tile_taps_are_ignored_when_no_gadget_needs_a_tile():
	var p := _planner()
	assert_false(p.tap_tile(3))


# --- forks -----------------------------------------------------------------------

func test_a_destination_in_the_right_lane_chooses_that_lane():
	var g := Factory.with_fork(2, Factory.tiles(2), Factory.tiles(2), 1)
	var p := _planner(g, 2)
	p.tap_card(5)
	var at_three := p.destinations().filter(func(d): return d.depth == 3)
	assert_eq(at_three.size(), 2, "one tile per lane")
	var right: TurnPlanner.Destination = at_three.filter(func(d): return d.column == TrenchLayout.RIGHT_LANE)[0]
	var report := p.tap_destination(right)
	assert_true(report.legal)
	assert_eq(p.dive.lane_choices[0], ForkBlock.RIGHT)
	assert_eq(TrenchLayout.player_column(p.dive), TrenchLayout.RIGHT_LANE)


func test_the_left_lane_is_the_default_destination_and_leaves_the_choice_alone():
	var g := Factory.with_fork(2, Factory.tiles(2), Factory.tiles(2), 1)
	var p := _planner(g, 2)
	p.tap_card(5)
	var left: TurnPlanner.Destination = p.destinations().filter(func(d): return d.depth == 3 and d.column == TrenchLayout.LEFT_LANE)[0]
	p.tap_destination(left)
	assert_eq(p.dive.lane_choices[0], ForkBlock.LEFT)


func test_lane_tiles_are_not_offered_once_the_player_is_inside_the_fork():
	var g := Factory.with_fork(2, Factory.tiles(2), Factory.tiles(2), 2)
	var p := _planner(g, 3) # inside, on the left lane
	p.tap_card(5)
	for d in p.destinations():
		assert_ne(d.column, TrenchLayout.RIGHT_LANE, "the lane is locked, so the other lane is unreachable")


# --- Salvage and Tow options ------------------------------------------------------

func test_salvage_defaults_to_grab_and_can_switch_to_dropping_the_dirtiest_loot():
	var g := TrenchGraph.new()
	for _d in 8:
		g.add_row(TrenchTile.plain())
	var p := _planner(g, 5)
	var light := Treasure.of_tier(1, 3)
	var heavy := Treasure.of_tier(4, 22)
	p.dive.set_carried([light, heavy] as Array[Treasure])
	p.tap_card(3)
	assert_false(p.preview().legal, "nothing to grab here")
	p.toggle_salvage_mode()
	assert_true(p.salvage_drop)
	assert_true(p.preview().legal, "drop one onto the empty tile")
	var report := p.tap_card(3)
	assert_true(report.legal)
	assert_eq(p.dive.carried, [light] as Array[Treasure], "the heaviest, thirstiest treasure goes first")


func test_the_drop_count_stays_within_what_is_carried():
	var p := _planner()
	p.dive.set_carried(Factory.weighted(2))
	p.tap_card(3)
	p.toggle_salvage_mode()
	p.adjust_drop(5)
	assert_eq(p.drop_count, 2)
	p.adjust_drop(-9)
	assert_eq(p.drop_count, 1)


func test_quick_hook_cycles_only_when_power_winch_allows_it():
	var p := _planner()
	p.tap_card(1)
	p.cycle_quick_hook()
	assert_eq(p.quick_hook, ActionCards.QUICK_HOOK_NONE, "level I has no hook")
	p.dive.run.card_levels[TOW] = 2
	p.dive.conveyor.batteries = 2
	p.set_batteries(2) # S=3, still below the hook's S>=4
	p.cycle_quick_hook()
	assert_eq(p.quick_hook, ActionCards.QUICK_HOOK_NONE)
	p.dive.conveyor.slots = [REB, SALV, SONAR, PROPS, TOW] as Array[String]
	p.tap_card(5)
	p.cycle_quick_hook()
	assert_eq(p.quick_hook, ActionCards.QUICK_HOOK_GRAB)
	p.cycle_quick_hook()
	assert_eq(p.quick_hook, ActionCards.QUICK_HOOK_BATTERY)
	p.cycle_quick_hook()
	assert_eq(p.quick_hook, ActionCards.QUICK_HOOK_NONE)


# --- change notification -------------------------------------------------------------

func _count_changes(p: TurnPlanner) -> Array:
	var count := [0]
	p.changed.connect(func(): count[0] += 1)
	return count


func test_every_selection_change_announces_itself():
	var p := _planner()
	var count := _count_changes(p)
	p.tap_card(2)
	assert_eq(count[0], 1)
	p.set_batteries(1)
	assert_eq(count[0], 2)
	p.tap_card(3)
	p.toggle_salvage_mode()
	p.adjust_drop(1)
	assert_eq(count[0], 5)
	p.clear()
	assert_eq(count[0], 6)


func test_gadget_changes_announce_themselves_too():
	var p := _planner()
	p.dive.run.hand.add(Gadgets.CONVEYOR_CLUTCH)
	var count := _count_changes(p)
	p.toggle_gadget(Gadgets.CONVEYOR_CLUTCH)
	assert_eq(count[0], 1)
	p.tap_card(3) # names the clutch target
	assert_eq(count[0], 2)
	p.toggle_gadget(Gadgets.CONVEYOR_CLUTCH)
	assert_eq(count[0], 3)


func test_a_commit_announces_the_cleared_selection_and_a_refusal_does_not():
	var p := _planner()
	p.tap_card(2)
	var count := _count_changes(p)
	p.tap_card(2) # Rebreather confirms
	assert_true(count[0] >= 1)
	var refused := _planner()
	refused.tap_card(3) # Salvage with nothing underfoot
	var quiet := _count_changes(refused)
	refused.tap_card(3)
	assert_eq(quiet[0], 0, "a refused play changes nothing")


func test_ignored_taps_stay_quiet():
	var p := _planner()
	var count := _count_changes(p)
	assert_false(p.tap_tile(3))
	assert_false(p.tap_treasure(0))
	p.tap_recycle(1)
	assert_eq(count[0], 0)


func test_rebinding_to_a_new_dive_clears_the_selection():
	var p := _planner()
	p.tap_card(2)
	var fresh := Factory.resolver_on(Factory.straight(10), 0)
	var count := _count_changes(p)
	p.bind(fresh)
	assert_same(p.dive, fresh)
	assert_false(p.has_selection())
	assert_eq(count[0], 1)
