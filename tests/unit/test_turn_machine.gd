extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


func _dive(graph: TrenchGraph = null, depth: int = 0) -> TurnResolver:
	return Factory.resolver_on(graph if graph != null else Factory.straight(24), depth)


# --- Phase 0: Submarine Lock -----------------------------------------------

func test_at_the_submarine_only_a_descent_with_propellers_is_allowed():
	var tr := _dive()
	var before := Factory.fingerprint(tr)
	for action in [
		TurnAction.rebreather(2, 0),
		TurnAction.sonar(4, 0),
		TurnAction.salvage(3, 0, true),
		TurnAction.tow_cable(1, 0, 1),
		TurnAction.recycle(5),
		TurnAction.propellers(5, 0, Direction.UP, 1),
		TurnAction.propellers(5, 0, Direction.DOWN, 0),
	]:
		var report := TurnMachine.execute(tr, action)
		assert_false(report.legal)
		assert_eq(report.reason, TurnReport.REASON_SUBMARINE_LOCK)
	assert_eq(Factory.fingerprint(tr), before, "refused turns change nothing")


func test_the_first_descent_is_legal():
	var tr := _dive()
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_true(report.legal)
	assert_eq(tr.depth, 3)


func test_a_gadget_plus_propellers_is_a_legal_first_turn():
	var tr := _dive()
	tr.run.hand.add(Gadgets.EMERGENCY_OVERCLOCK)
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 2, Direction.DOWN, 5).using_gadget(Gadgets.EMERGENCY_OVERCLOCK))
	assert_true(report.legal, report.reason)
	assert_eq(tr.depth, 5, "the two overclock batteries paid for S=7")
	assert_false(tr.run.hand.has(Gadgets.EMERGENCY_OVERCLOCK))


func test_a_gadget_does_not_unlock_other_cards_at_the_submarine():
	var tr := _dive()
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0).using_gadget(Gadgets.SPARE_O2_CANISTER))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_SUBMARINE_LOCK)
	assert_true(tr.run.hand.has(Gadgets.SPARE_O2_CANISTER), "refused turn does not burn the gadget")


func test_the_lock_only_applies_at_depth_zero():
	var tr := _dive(null, 4)
	assert_true(TurnMachine.execute(tr, TurnAction.rebreather(2, 0)).legal)


# --- Phases 1-5 --------------------------------------------------------------

func test_a_full_turn_reports_the_action_the_current_and_the_drain():
	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.with_current(Direction.DOWN, 2) if d == 6 else TrenchTile.plain())
	var tr := _dive(g, 3)
	tr.set_carried(Factory.weighted(2)) # drain 3, weight 2
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 3)) # S=5, 5-2=3
	assert_true(report.legal)
	assert_eq(report.depth_after_action, 6)
	assert_eq(report.depth, 8, "the down-current pushes two more")
	assert_eq(report.pushed_by_current, 2)
	assert_eq(report.o2_drain, 3)
	assert_eq(report.o2, TurnResolver.MAX_O2 - 3)
	assert_eq(report.outcome, TurnResolver.OUTCOME_OK)
	assert_eq(tr.depth, 8)


func test_the_gadget_acts_before_the_card():
	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.with_treasure(Treasure.of_tier(2, 8)) if d == 5 else TrenchTile.plain())
	var tr := _dive(g, 5)
	tr.run.hand.add(Gadgets.CONVEYOR_CLUTCH)
	# Salvage starts in slot 3; the Clutch slides it to slot 5, and only then is it played from there.
	var action := TurnAction.salvage(5, 0, true).using_gadget(Gadgets.CONVEYOR_CLUTCH, 3)
	var report := TurnMachine.execute(tr, action)
	assert_true(report.legal, report.reason)
	assert_eq(tr.carried.size(), 1)


func test_reaching_the_submarine_extracts_before_phases_three_and_four():
	var tr := _dive(null, 1)
	tr.o2 = 2
	tr.set_carried(Factory.weighted(4)) # drain 5, would black out
	var report := TurnMachine.execute(tr, TurnAction.tow_cable(1, 0, 1))
	assert_eq(report.outcome, TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(report.o2_drain, 0)
	assert_eq(tr.o2, 2)
	assert_true(tr.extracted)


func test_a_current_that_carries_you_home_also_extracts():
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.with_current(Direction.UP, 2))
	g.add_row(TrenchTile.plain())
	g.add_row(TrenchTile.plain())
	var tr := _dive(g, 3)
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.UP, 2)) # depth 1, current pushes up 2
	assert_eq(report.outcome, TurnResolver.OUTCOME_EXTRACTED)
	assert_eq(report.depth, 0)


func test_running_out_of_oxygen_in_phase_four_is_a_blackout():
	var tr := _dive(null, 5)
	tr.o2 = 1
	var report := TurnMachine.execute(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(report.outcome, TurnResolver.OUTCOME_BLACKOUT)
	assert_true(tr.blacked_out)


func test_the_drain_includes_the_scrubber_and_the_salvage_exemption():
	var scrub := _dive(null, 5)
	scrub.run.card_levels[REB] = 2
	scrub.set_carried(Factory.weighted(3)) # drain 4
	scrub.conveyor.batteries = 2
	var report := TurnMachine.execute(scrub, TurnAction.rebreather(2, 2)) # S=4: -2 drain
	assert_eq(report.o2_drain, 2)

	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.with_treasure(Treasure.of_tier(3, 13)) if d == 5 else TrenchTile.plain())
	var haul := _dive(g, 5)
	haul.conveyor.slots = [TOW, REB, SONAR, PROPS, SALV] as Array[String]
	haul.conveyor.batteries = 1
	var grab := TurnMachine.execute(haul, TurnAction.salvage(5, 1, true)) # S=6: new loot's drain ignored
	assert_true(grab.legal, grab.reason)
	assert_eq(grab.o2_drain, 1)


func test_phase_five_ends_the_turn():
	var tr := _dive(null, 4)
	tr.run.hand.add(Gadgets.REVERSE_GEAR)
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	assert_true(TurnMachine.execute(tr, TurnAction.rebreather(2, 0).using_gadget(Gadgets.REVERSE_GEAR)).legal) # Reverse Gear moves Tow to slot 5 and Props to slot 1
	assert_eq(tr.turn_counter, 1)
	assert_false(tr.gadget_used_this_turn, "next turn may use a gadget again")
	assert_true(TurnMachine.execute(tr, TurnAction.recycle(5).using_gadget(Gadgets.SPARE_O2_CANISTER)).legal)
	assert_eq(tr.turn_counter, 2)


func test_recycle_shifts_the_conveyor_and_earns_a_battery():
	var tr := _dive(null, 4)
	var report := TurnMachine.execute(tr, TurnAction.recycle(5))
	assert_true(report.legal)
	assert_eq(tr.conveyor.batteries, 1)
	assert_eq(report.batteries, 1)
	assert_eq(tr.conveyor.slots[0], PROPS)


func test_a_turn_is_all_or_nothing():
	var tr := _dive(null, 4)
	tr.run.hand.add(Gadgets.REVERSE_GEAR)
	var before := Factory.fingerprint(tr)
	# After Reverse Gear slot 4 holds Sonar, not Propellers, so the card is illegal.
	var report := TurnMachine.execute(tr, TurnAction.propellers(4, 0, Direction.DOWN, 1).using_gadget(Gadgets.REVERSE_GEAR))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_CARD)
	assert_eq(Factory.fingerprint(tr), before, "the gadget was rolled back")
	assert_true(tr.run.hand.has(Gadgets.REVERSE_GEAR))


func test_an_illegal_gadget_is_reported_as_such():
	var tr := _dive(null, 4)
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0).using_gadget(Gadgets.REVERSE_GEAR))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_GADGET, "not in hand")


func test_a_finished_dive_accepts_no_more_turns():
	var tr := _dive(null, 1)
	TurnMachine.execute(tr, TurnAction.tow_cable(1, 0, 1))
	var report := TurnMachine.execute(tr, TurnAction.rebreather(2, 0))
	assert_false(report.legal)
	assert_eq(report.reason, TurnReport.REASON_DIVE_OVER)


func test_out_of_range_targets_are_refused():
	var tr := _dive(null, 4)
	tr.set_carried(Factory.weighted(1))
	tr.run.hand.add(Gadgets.BALLAST_BALLOON)
	tr.run.hand.add(Gadgets.HYDRO_ANCHOR)
	for action in [
		TurnAction.salvage(3, 0, false, [5] as Array[int]),
		TurnAction.sonar(4, 0, [99] as Array[int]),
		TurnAction.rebreather(2, 0).using_gadget(Gadgets.BALLAST_BALLOON, 0, 7),
		TurnAction.rebreather(2, 0).using_gadget(Gadgets.HYDRO_ANCHOR, 0, -1, 99),
	]:
		var report := TurnMachine.execute(tr, action)
		assert_false(report.legal)


func test_landing_on_a_cache_reports_the_draw_and_feeds_the_hand():
	var g := TrenchGraph.new()
	for d in range(1, 9):
		var tile := TrenchTile.plain()
		tile.has_gadget_cache = d == 3
		g.add_row(tile)
	var run := RunLoop.new(g, 4)
	run.begin_dive()
	var report := TurnMachine.execute(run.resolver, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_eq(report.gadget_draws, [Vector2i(1, 1)] as Array[Vector2i])
	assert_eq(run.state.hand.current_offer().size(), 1)


func test_sonar_targets_are_named_by_tile_index_and_counted_in_the_report():
	var g := TrenchGraph.new()
	for d in range(1, 9):
		g.add_row(TrenchTile.with_treasure(Treasure.of_tier(1, 3)) if d == 5 else TrenchTile.plain())
	var tr := _dive(g, 4)
	var index := g.tile_index(g.tile_at(5, []))
	var report := TurnMachine.execute(tr, TurnAction.sonar(4, 0, [index] as Array[int]))
	assert_true(report.legal, report.reason)
	assert_eq(report.revealed_count, 1)
	assert_true(g.tile_at(5, []).revealed)
