extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


## A dive already past the turn-start drain, so the player may act.
func _turn(spec: String = "..............", depth: int = 0) -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	tr.start_dive()
	tr.depth = depth
	tr.begin_turn()
	return tr


func _fingerprint(tr: TurnResolver) -> Array:
	return [tr.depth, tr.o2, tr.conveyor.slot_names(), tr.conveyor.power_cells, tr.carried.size(),
		tr.extracted, tr.blacked_out, tr.run.hand.tools.size(), tr.turn_number]


# --- a card play: power_cells, effect, belt shift, tiles, next drain ------------------

func test_a_card_is_played_at_its_slot_strength_and_slides_to_slot_one():
	var tr := _turn()
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 5))
	assert_true(report.legal, report.reason)
	assert_eq(tr.depth, 5)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([PROPS, TOW, REB, SALV, SONAR]))


func test_batteries_add_strength_and_are_spent():
	var tr := _turn()
	tr.conveyor.power_cells = 2
	var report := TurnMachine.execute(tr, TurnAction.propellers(3 + 0, 0, Direction.DOWN, 0))
	assert_false(report.legal, "slot 3 holds Salvage, not Propellers")
	var ok := TurnMachine.execute(tr, TurnAction.propellers(5, 2, Direction.DOWN, 7))
	assert_true(ok.legal, ok.reason)
	assert_eq([tr.depth, tr.conveyor.power_cells], [7, 0])


func test_spending_more_batteries_than_held_is_refused():
	var tr := _turn()
	tr.conveyor.power_cells = 1
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 2, Direction.DOWN, 1))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_POWER_CELLS)


func test_the_card_must_match_the_card_in_the_slot():
	var tr := _turn()
	var report := TurnMachine.execute(tr, TurnAction.rebreather(5, 0))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_CARD)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))


func test_the_slot_must_exist():
	var tr := _turn()
	assert_false(TurnMachine.execute(tr, TurnAction.propellers(0, 0, Direction.DOWN, 1)).legal)
	assert_false(TurnMachine.execute(tr, TurnAction.propellers(6, 0, Direction.DOWN, 1)).legal)


func test_batteries_are_spent_before_the_effect_so_sonar_can_refill_them():
	var tr := _turn("1" + "4" + "........", 0)
	tr.run.card_levels[SONAR] = 2
	tr.conveyor.power_cells = 3
	var report := TurnMachine.execute(tr, TurnAction.sonar(4, 3))
	assert_true(report.legal, report.reason)
	assert_eq(tr.conveyor.power_cells, 1, "spent 3, then +1 for the 4-dot reveal")


# --- turn order -------------------------------------------------------------------

func test_the_next_turns_oxygen_drain_follows_the_belt_shift_and_tile_trigger():
	var tr := _turn()
	assert_eq(tr.o2, 24, "this turn's drain already paid")
	tr.o2 = 10
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0))
	assert_true(report.legal)
	assert_eq(report.o2_drain, 1)
	assert_eq(tr.o2, 10 + 2 - 1, "+2 from Rebreather, then the next turn starts with 1 drain")
	assert_eq(tr.turn_number, 1)


func test_the_report_separates_the_breath_from_the_next_turns_drain():
	var tr := _turn()
	tr.o2 = 10
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0))
	assert_eq(report.o2_restored, 2)
	assert_eq(report.o2_drain, 1)
	assert_eq(report.o2, 11)


func test_the_reported_breath_is_what_the_cap_allowed():
	var tr := _turn()
	tr.o2 = tr.max_o2() - 1
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0))
	assert_eq(report.o2_restored, 1)


func test_other_cards_report_no_breath():
	var tr := _turn("..........", 0)
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_eq(report.o2_restored, 0)


func test_a_current_pushes_after_the_action_and_before_the_next_drain():
	var tr := _turn("..>...", 0)
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_eq(report.depth_after_action, 3)
	assert_eq(report.pushed_by_current, 1)
	assert_eq(report.depth, 4)


func test_a_vent_entered_by_the_action_pays_oxygen_and_weighs_on_the_next_turn():
	var tr := _turn("v.....", 0)
	tr.o2 = 10
	TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(tr.o2, 10 + 2 - 1)
	assert_eq(tr.weight_penalty, 1, "the next turn is already weighed down")


func test_blackout_happens_when_the_next_turns_drain_reaches_zero():
	var tr := _turn()
	tr.o2 = 2
	tr.set_carried(Factory.loot(2))
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(report.outcome, TurnResolver.OUTCOME_BLACKOUT)
	assert_true(tr.blacked_out)
	assert_eq(tr.o2, 0)
	assert_eq(report.o2_drain, 3)


func test_surfacing_with_oxygen_ends_the_dive_without_another_drain():
	var tr := _turn("..........", 2)
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.UP, 3))
	assert_eq(report.outcome, TurnResolver.OUTCOME_EXTRACTED)
	assert_true(tr.extracted)
	assert_eq(tr.o2, 24, "no further drain")
	assert_eq(report.o2_drain, 0)


func test_a_current_can_carry_you_home_but_a_surfaced_dive_is_not_drained():
	var tr := _turn("<.....", 1)
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0))
	assert_eq(report.outcome, TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(tr.depth, 0)


func test_a_finished_dive_refuses_further_turns():
	var tr := _turn()
	tr.extracted = true
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_DIVE_OVER)


# --- flush --------------------------------------------------------------------------

func test_flushing_slot_five_moves_it_to_slot_one_for_a_battery_without_its_effect():
	var tr := _turn("..............", 3)
	var report := TurnMachine.execute(tr, TurnAction.flush(5))
	assert_true(report.legal, report.reason)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([PROPS, TOW, REB, SALV, SONAR]))
	assert_eq(tr.conveyor.power_cells, 1)
	assert_eq(tr.depth, 3, "the Propellers effect was not used")


func test_slots_one_and_two_cannot_flush():
	var tr := _turn()
	var before := _fingerprint(tr)
	for slot in [1, 2]:
		var report := TurnMachine.execute(tr, TurnAction.flush(slot))
		assert_false(report.legal, "slot %d" % slot)
		assert_eq(report.reason, TurnReport.REASON_FLUSH)
	assert_eq(_fingerprint(tr), before)


func test_flushing_slot_four_cycles_without_a_battery_or_the_cards_effect():
	var tr := _turn("..............", 3)
	var report := TurnMachine.execute(tr, TurnAction.flush(4))
	assert_true(report.legal, report.reason)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([SONAR, TOW, REB, SALV, PROPS]))
	assert_eq(tr.conveyor.power_cells, 0)
	assert_eq(tr.depth, 3)
	assert_eq(report.power_cells, 0)


func test_flushing_slot_three_cycles_salvage_to_the_front():
	var tr := _turn()
	var report := TurnMachine.execute(tr, TurnAction.flush(3))
	assert_true(report.legal, report.reason)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([SALV, TOW, REB, SONAR, PROPS]))
	assert_eq(tr.conveyor.power_cells, 0)


func test_a_cycle_flush_still_pays_the_next_drain_and_triggers_tiles():
	var plain := _turn("..>...", 2)
	var report := TurnMachine.execute(plain, TurnAction.flush(3))
	assert_eq(report.pushed_by_current, 0, "depth 2 is plain sand")
	assert_eq(plain.o2, 23)
	var on_current := _turn("..>...", 3)
	assert_eq(TurnMachine.execute(on_current, TurnAction.flush(3)).pushed_by_current, 1, "ending on a current still pushes")


func test_a_cycle_flush_cannot_spend_batteries_either():
	var tr := _turn()
	tr.conveyor.power_cells = 2
	var action := TurnAction.flush(4)
	action.power_cells = 1
	assert_false(TurnMachine.execute(tr, action).legal)
	assert_eq(tr.conveyor.power_cells, 2)


func test_a_cycle_at_the_battery_cap_wastes_nothing_and_shifts_the_belt():
	var tr := _turn()
	tr.conveyor.power_cells = 3
	assert_true(TurnMachine.execute(tr, TurnAction.flush(4)).legal)
	assert_eq(tr.conveyor.power_cells, 3)
	assert_eq(tr.conveyor.slots[0], SONAR)


func test_the_preview_of_a_cycle_matches_the_real_one():
	var tr := _turn()
	var preview := TurnMachine.simulate(tr, TurnAction.flush(4))
	var real := TurnMachine.execute(tr, TurnAction.flush(4))
	assert_eq([preview.legal, preview.power_cells, preview.o2], [real.legal, real.power_cells, real.o2])
	assert_eq(preview.after.conveyor.slot_names(), tr.conveyor.slot_names())


func test_a_flush_at_the_battery_cap_still_shifts_the_belt():
	var tr := _turn()
	tr.conveyor.power_cells = 3
	var report := TurnMachine.execute(tr, TurnAction.flush(5))
	assert_true(report.legal)
	assert_eq(tr.conveyor.power_cells, 3)
	assert_eq(tr.conveyor.slots[0], PROPS)


func test_a_flush_cannot_also_spend_batteries():
	var tr := _turn()
	tr.conveyor.power_cells = 2
	var action := TurnAction.flush(5)
	action.power_cells = 1
	assert_false(TurnMachine.execute(tr, action).legal)


func test_a_flush_still_pays_the_drain_for_the_next_turn_and_ends_on_tiles():
	var tr := _turn("..>...", 2)
	var report := TurnMachine.execute(tr, TurnAction.flush(5))
	assert_eq(report.pushed_by_current, 0, "depth 2 is plain sand")
	assert_eq(tr.o2, 23)


# --- salvage through the machine ------------------------------------------------------

func test_salvage_pickup_and_drop_run_through_a_turn():
	var tr := _turn("..2....", 3)
	tr.conveyor.slots = [PROPS, TOW, REB, SONAR, SALV] as Array[String]
	var pick := TurnMachine.execute(tr, TurnAction.salvage(5, 0, true))
	assert_true(pick.legal, pick.reason)
	assert_eq(tr.carried.size(), 1)
	assert_eq(tr.o2, 24 - 2, "drain next turn: 1 + 1 treasure")
	tr.conveyor.slots = [PROPS, TOW, REB, SONAR, SALV] as Array[String]
	var drop := TurnMachine.execute(tr, TurnAction.salvage(5, 0, false, 0))
	assert_true(drop.legal, drop.reason)
	assert_eq(tr.carried.size(), 0)


func test_salvage_that_cannot_lift_or_drop_is_refused_atomically():
	var tr := _turn("..5....", 3)
	tr.trench.tile_at(3).revealed = true
	var before := _fingerprint(tr)
	var report := TurnMachine.execute(tr, TurnAction.salvage(3, 0, true))
	assert_false(report.legal)
	assert_eq(_fingerprint(tr), before)


# --- tools before the action --------------------------------------------------------

func test_a_gadget_is_played_before_the_action_and_does_not_shift_the_belt():
	var tr := _turn()
	tr.o2 = 10
	tr.run.hand.add(Tools.SPARE_TANK)
	var action := TurnAction.rebreather(2, 0).using_tool(Tools.SPARE_TANK)
	var report := TurnMachine.execute(tr, action)
	assert_true(report.legal, report.reason)
	assert_eq(tr.o2, 10 + 5 + 2 - 1)
	assert_false(tr.run.hand.has(Tools.SPARE_TANK))


func test_gadget_batteries_can_be_spent_on_the_same_turns_action():
	var tr := _turn()
	tr.run.hand.add(Tools.EMERGENCY_OVERCLOCK)
	var action := TurnAction.propellers(5, 2, Direction.DOWN, 7).using_tool(Tools.EMERGENCY_OVERCLOCK)
	var report := TurnMachine.execute(tr, action)
	assert_true(report.legal, report.reason)
	assert_eq(tr.depth, 7)


func test_a_refused_card_after_a_gadget_leaves_the_whole_dive_untouched():
	var tr := _turn()
	tr.run.hand.add(Tools.REVERSE_GEAR)
	var before := _fingerprint(tr)
	var action := TurnAction.rebreather(5, 0).using_tool(Tools.REVERSE_GEAR)
	var report := TurnMachine.execute(tr, action)
	assert_false(report.legal)
	assert_eq(_fingerprint(tr), before)
	assert_true(tr.run.hand.has(Tools.REVERSE_GEAR))


func test_a_gadget_that_is_not_held_refuses_the_turn():
	var tr := _turn()
	var action := TurnAction.propellers(5, 0, Direction.DOWN, 1).using_tool(Tools.REVERSE_GEAR)
	var report := TurnMachine.execute(tr, action)
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_GADGET)


func test_gadget_targets_name_treasures_and_tiles_by_index_and_depth():
	var tr := _turn("....5.....", 3)
	tr.run.hand.add(Tools.MAGNETIC_GRAPPLE)
	var action := TurnAction.propellers(5, 0, Direction.DOWN, 0).using_tool(Tools.MAGNETIC_GRAPPLE, 0, -1, 5)
	assert_true(TurnMachine.execute(tr, action).legal)
	assert_eq(tr.carried.size(), 1)
	var bad := TurnAction.propellers(1, 0, Direction.DOWN, 0).using_tool(Tools.MAGNETIC_GRAPPLE, 0, -1, 99)
	assert_eq(TurnMachine.execute(tr, bad).reason, TurnReport.REASON_TARGET)


# --- reports and previews ---------------------------------------------------------------

func test_the_report_counts_sonar_reveals_and_gadget_draws():
	var tr := _turn("1.1.1....")
	var sonar := TurnMachine.execute(tr, TurnAction.sonar(4, 0))
	assert_eq(sonar.revealed_count, 4 - 1, "three mystery tiles exist")
	var salvage := _turn("..4....", 3)
	salvage.run.card_levels[SALV] = 2
	salvage.conveyor.slots = [PROPS, TOW, REB, SONAR, SALV] as Array[String]
	var report := TurnMachine.execute(salvage, TurnAction.salvage(5, 0, true))
	assert_eq(report.tool_draws, [Vector2i(1, 1)] as Array[Vector2i])


func test_simulating_a_turn_never_touches_the_dive():
	var tr := _turn("..>..v..3", 1)
	tr.set_carried(Factory.loot(1))
	var before := _fingerprint(tr)
	var report := TurnMachine.simulate(tr, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_true(report.legal)
	assert_ne(report.after, tr)
	assert_eq(_fingerprint(tr), before)
	assert_true(tr.trench.tile_at(6).has_vent)


func test_the_preview_matches_the_real_turn_exactly():
	var actions: Array[TurnAction] = [
		TurnAction.propellers(5, 0, Direction.DOWN, 4),
		TurnAction.rebreather(2, 0),
		TurnAction.flush(5),
		TurnAction.sonar(4, 0),
		TurnAction.tow_cable(1, 0, 1),
	]
	for action in actions:
		var tr := _turn("..>c.v..3.....", 3)
		tr.o2 = 12
		var preview := TurnMachine.simulate(tr, action)
		var real := TurnMachine.execute(tr, action)
		assert_eq(preview.legal, real.legal)
		assert_eq(
			[preview.depth, preview.o2, preview.outcome, preview.power_cells, preview.pushed_by_current],
			[real.depth, real.o2, real.outcome, real.power_cells, real.pushed_by_current])
		assert_eq(_fingerprint(preview.after), _fingerprint(tr))


# --- a three-card belt (tutorial) ----------------------------------------------------

func test_a_three_card_belt_can_cycle_slot_three_but_has_no_slot_four_or_five_to_flush():
	var tr := _turn()
	tr.conveyor.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	var before := _fingerprint(tr)
	for slot in [1, 2, 4, 5]:
		var report := TurnMachine.execute(tr, TurnAction.flush(slot))
		assert_false(report.legal, "slot %d" % slot)
		assert_eq(report.reason, TurnReport.REASON_FLUSH)
	assert_eq(_fingerprint(tr), before)
	var cycle := TurnMachine.execute(tr, TurnAction.flush(3))
	assert_true(cycle.legal)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([PROPS, REB, SALV]))
	assert_eq(tr.conveyor.power_cells, 0)


func test_a_three_card_belt_plays_and_shifts_normally():
	var tr := _turn()
	tr.conveyor.reset_to_dive_default(ConveyorState.TUTORIAL_ORDER)
	var report := TurnMachine.execute(tr, TurnAction.propellers(3, 0, Direction.DOWN, 3))
	assert_true(report.legal, report.reason)
	assert_eq(tr.depth, 3)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([PROPS, REB, SALV]))


func test_req_loop_001_turn_runs_five_steps_in_order():
	var tr := _turn(">......", 0)
	assert_eq(tr.o2, 24, "step 1: the drain is paid before the player acts")
	tr.o2 = 10
	tr.run.hand.add(Tools.REVERSE_GEAR)
	var action := TurnAction.propellers(1, 0, Direction.DOWN, 1).using_tool(Tools.REVERSE_GEAR)
	var report := TurnMachine.execute(tr, action)
	assert_true(report.legal, "step 2 swaps the ends, so Propellers sits in slot 1 for step 3: %s" % report.reason)
	assert_eq(report.depth_after_action, 1, "step 3: the card moved the diver one tile")
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([PROPS, REB, SALV, SONAR, TOW]), "step 4: the belt shift")
	assert_eq(report.pushed_by_current, 1, "step 5: the tile trigger pushes after the action")
	assert_eq([tr.depth, tr.o2, tr.turn_number], [2, 10 - 1, 1], "then the next turn's drain")


func test_req_loop_006_any_legal_play_at_depth_zero():
	var actions := [
		TurnAction.propellers(5, 0, Direction.DOWN, 1),
		TurnAction.rebreather(2, 0),
		TurnAction.sonar(4, 0),
		TurnAction.flush(5),
		TurnAction.flush(3),
	]
	for action in actions:
		var tr := _turn("......", 0)
		var report := TurnMachine.execute(tr, action)
		assert_true(report.legal, "%s at depth 0: %s" % [action.kind, report.reason])
