extends GutTest

## simulate_action() must predict execute_turn() exactly and must never touch
## the dive, the gadget deck's RNG, or the hand.

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


func _same_report(a: TurnReport, b: TurnReport) -> bool:
	return a.legal == b.legal and a.reason == b.reason and a.depth_after_action == b.depth_after_action \
		and a.depth == b.depth and a.pushed_by_current == b.pushed_by_current and a.o2 == b.o2 \
		and a.o2_drain == b.o2_drain and a.outcome == b.outcome and a.batteries == b.batteries \
		and a.revealed_count == b.revealed_count and a.gadget_draws == b.gadget_draws


func _report_text(r: TurnReport) -> String:
	return "legal=%s %s after=%d depth=%d push=%d o2=%d drain=%d %s bat=%d rev=%d draws=%s" % [
		r.legal, r.reason, r.depth_after_action, r.depth, r.pushed_by_current, r.o2, r.o2_drain,
		r.outcome, r.batteries, r.revealed_count, str(r.gadget_draws)]


## Preview, preview again, execute; everything must line up.
func _check(tr: TurnResolver, action: TurnAction, label: String) -> TurnReport:
	var before := Factory.fingerprint(tr)
	var preview := TurnMachine.simulate(tr, action)
	assert_eq(Factory.fingerprint(tr), before, "%s: preview must not change the dive" % label)
	var again := TurnMachine.simulate(tr, action)
	assert_true(_same_report(preview, again), "%s: previews are repeatable" % label)
	var real := TurnMachine.execute(tr, action)
	assert_true(_same_report(preview, real), "%s: preview %s vs real %s" % [label, _report_text(preview), _report_text(real)])
	if real.legal:
		assert_eq(Factory.fingerprint(tr), Factory.fingerprint(preview.after), "%s: real state equals previewed state" % label)
	else:
		assert_eq(Factory.fingerprint(tr), before, "%s: a refused turn changes nothing" % label)
	return real


func _row_trench(features: Dictionary) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, 17):
		g.add_row(features.get(d, TrenchTile.plain()))
	return g


func _dive(g: TrenchGraph, depth: int) -> TurnResolver:
	return Factory.resolver_on(g, depth)


# --- scripted scenarios -----------------------------------------------------

func test_movement_into_currents_and_vents():
	var down := _row_trench({6: TrenchTile.with_current(Direction.DOWN, 2)})
	_check(_dive(down, 3), TurnAction.propellers(5, 0, Direction.DOWN, 3), "down-current")
	var up := _row_trench({6: TrenchTile.with_current(Direction.UP, 1)})
	_check(_dive(up, 3), TurnAction.propellers(5, 0, Direction.DOWN, 3), "up-current")
	var home := _row_trench({1: TrenchTile.with_current(Direction.UP, 2)})
	var r := _check(_dive(home, 3), TurnAction.propellers(5, 0, Direction.UP, 2), "current to the sub")
	assert_eq(r.outcome, TurnResolver.OUTCOME_EXTRACTED)
	var vent := _row_trench({6: TrenchTile.vent()})
	var on_vent := _check(_dive(vent, 3), TurnAction.propellers(5, 0, Direction.DOWN, 3), "active vent")
	assert_eq(on_vent.o2, TurnResolver.MAX_O2 - 1, "vent +2 then drain 1 from a full tank")
	var spent := TrenchTile.vent()
	spent.vent_dormant = true
	_check(_dive(_row_trench({6: spent}), 3), TurnAction.propellers(5, 0, Direction.DOWN, 3), "dormant vent")


func test_the_preview_shows_range_current_and_oxygen():
	var g := _row_trench({6: TrenchTile.with_current(Direction.DOWN, 2)})
	var tr := _dive(g, 3)
	tr.set_carried(Factory.weighted(2))
	var preview := TurnMachine.simulate(tr, TurnAction.propellers(5, 0, Direction.DOWN, 3))
	assert_eq(preview.depth_after_action, 6, "range")
	assert_eq(preview.pushed_by_current, 2, "current ghost arrow")
	assert_eq(preview.depth, 8)
	assert_eq(preview.o2_drain, 3, "O2 split bar")
	assert_eq(preview.o2, TurnResolver.MAX_O2 - 3)
	assert_eq(tr.depth, 3, "and nothing moved")


func test_cards_at_both_levels():
	var loot := TrenchTile.with_treasure(Treasure.of_tier(3, 13))
	var level_two := _dive(_row_trench({5: loot}), 5)
	level_two.run.card_levels[ConveyorState.ID_TOW] = 2
	level_two.conveyor.slots = [REB, SALV, SONAR, PROPS, TOW] as Array[String]
	_check(level_two, TurnAction.tow_cable(5, 0, 3, ActionCards.QUICK_HOOK_GRAB), "quick-hook grab")

	var haul := _dive(_row_trench({5: TrenchTile.with_treasure(Treasure.of_tier(3, 13))}), 5)
	haul.conveyor.slots = [TOW, REB, SONAR, PROPS, SALV] as Array[String]
	haul.conveyor.batteries = 1
	_check(haul, TurnAction.salvage(5, 1, true), "S6 grab with drain exemption")

	var swap := _dive(_row_trench({5: TrenchTile.with_treasure(Treasure.of_tier(3, 13))}), 5)
	swap.run.card_levels[SALV] = 2
	swap.set_carried(Factory.weighted(1))
	_check(swap, TurnAction.salvage(3, 0, true, [0] as Array[int]), "hot-swap")

	var reach := _dive(_row_trench({6: TrenchTile.with_treasure(Treasure.of_tier(2, 8))}), 5)
	reach.run.card_levels[SALV] = 2
	_check(reach, TurnAction.salvage(3, 0, true, [] as Array[int], reach.trench.tile_index(reach.trench.tile_at(6, []))), "reach claw")

	var breather := _dive(_row_trench({}), 5)
	breather.run.card_levels[REB] = 2
	breather.set_carried(Factory.weighted(3))
	breather.conveyor.batteries = 2
	_check(breather, TurnAction.rebreather(2, 2), "rebreather II overcharge and scrubber")

	var recycler := _dive(_row_trench({}), 5)
	_check(recycler, TurnAction.recycle(4), "recycle")


func test_gadget_plus_card_combinations():
	var loot := TrenchTile.with_treasure(Treasure.of_tier(2, 8))
	var clutch := _dive(_row_trench({5: loot}), 5)
	clutch.run.hand.add(Gadgets.CONVEYOR_CLUTCH)
	_check(clutch, TurnAction.salvage(5, 0, true).using_gadget(Gadgets.CONVEYOR_CLUTCH, 3), "clutch then salvage")

	var first := _dive(_row_trench({}), 0)
	first.run.hand.add(Gadgets.EMERGENCY_OVERCLOCK)
	_check(first, TurnAction.propellers(5, 2, Direction.DOWN, 5).using_gadget(Gadgets.EMERGENCY_OVERCLOCK), "overclock then first descent")

	var down := _row_trench({7: TrenchTile.with_current(Direction.DOWN, 2)})
	var anchor := _dive(down, 5)
	anchor.run.hand.add(Gadgets.HYDRO_ANCHOR)
	var tile_index := anchor.trench.tile_index(anchor.trench.tile_at(7, []))
	_check(anchor, TurnAction.propellers(5, 0, Direction.DOWN, 2).using_gadget(Gadgets.HYDRO_ANCHOR, 0, -1, tile_index), "anchor flips the current you land on")

	var monolith := Treasure.of_tier(4, 22)
	var ballast := _dive(_row_trench({}), 8)
	ballast.set_carried([monolith] as Array[Treasure])
	ballast.run.hand.add(Gadgets.BALLAST_BALLOON)
	var r := _check(ballast, TurnAction.propellers(5, 0, Direction.UP, 4).using_gadget(Gadgets.BALLAST_BALLOON, 0, 0), "ballast then climb")
	assert_eq(r.o2_drain, 1)
	assert_eq(r.depth, 4, "weightless, so S=5 moves a full 4")

	var vent := _row_trench({5: TrenchTile.vent()})
	var siphon := _dive(vent, 5)
	siphon.o2 = 10
	siphon.run.hand.add(Gadgets.THERMAL_SIPHON)
	_check(siphon, TurnAction.rebreather(2, 0).using_gadget(Gadgets.THERMAL_SIPHON), "siphon then rebreather")


func test_refused_turns_report_the_same_reason_before_and_after():
	var tr := _dive(_row_trench({}), 0)
	_check(tr, TurnAction.rebreather(2, 0), "submarine lock")
	var mid := _dive(_row_trench({}), 5)
	_check(mid, TurnAction.propellers(3, 0, Direction.DOWN, 1), "wrong slot")
	_check(mid, TurnAction.rebreather(2, 0).using_gadget(Gadgets.REVERSE_GEAR), "gadget not held")
	_check(mid, TurnAction.sonar(4, 0, [999] as Array[int]), "bad tile index")


func test_blackout_and_extraction_turns():
	var low := _dive(_row_trench({}), 5)
	low.o2 = 1
	var out := _check(low, TurnAction.propellers(5, 0, Direction.DOWN, 1), "blackout")
	assert_eq(out.outcome, TurnResolver.OUTCOME_BLACKOUT)
	var near := _dive(_row_trench({}), 1)
	near.o2 = 1
	near.set_carried(Factory.weighted(4))
	var home := _check(near, TurnAction.tow_cable(1, 0, 1), "extract before drain")
	assert_eq(home.o2, 1)


func test_a_fork_turn_follows_the_chosen_lane():
	var right: Array[TrenchTile] = [TrenchTile.with_current(Direction.DOWN, 1), TrenchTile.plain()]
	var g := Factory.with_fork(2, Factory.tiles(2), right, 2)
	var tr := _dive(g, 2)
	assert_true(tr.choose_lane(0, ForkBlock.RIGHT))
	var r := _check(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1), "right lane current")
	assert_eq(r.pushed_by_current, 1)


# --- previews are side-effect free -------------------------------------------

func test_previews_do_not_consume_gadget_luck_or_create_offers():
	var graph_a := Factory.straight(8)
	graph_a.segments[2].has_gadget_cache = true
	var graph_b := graph_a.clone()
	var a := RunLoop.new(graph_a, 21)
	var b := RunLoop.new(graph_b, 21)
	a.begin_dive()
	b.begin_dive()
	var action := TurnAction.propellers(5, 0, Direction.DOWN, 3) # lands on the cache
	for _i in 6:
		TurnMachine.simulate(a.resolver, action)
	assert_eq(a.state.hand.pending_offer_count(), 0, "a preview draws nothing")
	TurnMachine.execute(a.resolver, action)
	TurnMachine.execute(b.resolver, action)
	assert_eq(a.state.hand.current_offer(), b.state.hand.current_offer(), "same luck with or without previews")


func test_previewing_sonar_does_not_reveal_or_draw():
	var g := Factory.straight(8)
	g.segments[4] = TrenchTile.with_treasure(Treasure.of_tier(1, 3))
	var run := RunLoop.new(g, 5)
	run.begin_dive()
	run.resolver.depth = 3
	var preview := TurnMachine.simulate(run.resolver, TurnAction.sonar(4, 0))
	assert_eq(preview.revealed_count, 1)
	assert_eq(preview.gadget_draws, [Vector2i(1, 1)] as Array[Vector2i])
	assert_false(g.tile_at(5, []).revealed)
	assert_eq(run.state.hand.pending_offer_count(), 0)


# --- fuzz --------------------------------------------------------------------

func _random_action(tr: TurnResolver, rng: RandomNumberGenerator) -> TurnAction:
	var flat_size := tr.trench.flat_tiles().size()
	var pick := rng.randi_range(0, 5)
	var card_for := [PROPS, TOW, SALV, REB, SONAR]
	var slot := 0
	if pick < 5:
		slot = tr.conveyor.slots.find(card_for[pick]) + 1
		if rng.randf() < 0.15:
			slot = rng.randi_range(1, 5)
	else:
		slot = rng.randi_range(1, 5)
	var k := rng.randi_range(0, 2)
	var action: TurnAction
	match pick:
		0: action = TurnAction.propellers(slot, k, [Direction.DOWN, Direction.UP][rng.randi_range(0, 1)], rng.randi_range(0, 7))
		1: action = TurnAction.tow_cable(slot, k, rng.randi_range(0, 4), rng.randi_range(0, 2))
		2: action = TurnAction.salvage(slot, k, rng.randf() < 0.7, _random_indices(rng, tr.carried.size(), 1), rng.randi_range(-1, flat_size - 1) if rng.randf() < 0.2 else -1)
		3: action = TurnAction.rebreather(slot, k)
		4: action = TurnAction.sonar(slot, k, _random_indices(rng, flat_size, 2) if rng.randf() < 0.3 else ([] as Array[int]), rng.randi_range(0, 4) if rng.randf() < 0.3 else 0)
		_: action = TurnAction.recycle(slot)
	if not tr.run.hand.gadgets.is_empty() and rng.randf() < 0.5:
		var id: String = tr.run.hand.gadgets[rng.randi_range(0, tr.run.hand.gadgets.size() - 1)]
		action.using_gadget(id, rng.randi_range(0, 5), rng.randi_range(-1, tr.carried.size() - 1), rng.randi_range(-1, flat_size - 1))
	return action


func _random_indices(rng: RandomNumberGenerator, size: int, max_count: int) -> Array[int]:
	var picked: Array[int] = []
	if size > 0:
		for _i in rng.randi_range(0, max_count):
			picked.append(rng.randi_range(0, size - 1))
	return picked


func test_random_turns_on_generated_trenches_always_preview_exactly():
	var legal_turns := 0
	var refused_turns := 0
	for seed_value in 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + seed_value
		var run := RunLoop.new(TrenchGenerator.generate(seed_value), seed_value)
		run.state.card_levels[SALV] = 2
		run.state.card_levels[SONAR] = 2
		run.state.card_levels[TOW] = 2
		run.state.hand.add(Gadgets.ALL[seed_value])
		run.state.hand.add(Gadgets.ALL[seed_value + 3])
		run.begin_dive()
		run.resolver.conveyor.batteries = 5
		for turn in 120:
			if run.resolver.extracted or run.resolver.blacked_out:
				run.end_dive()
				if run.is_complete() or not run.begin_dive():
					break
				run.resolver.conveyor.batteries = 5
			var action := _random_action(run.resolver, rng)
			var report := _check(run.resolver, action, "seed %d turn %d" % [seed_value, turn])
			if report.legal:
				legal_turns += 1
			else:
				refused_turns += 1
			if run.state.hand.has_pending_offer():
				run.state.hand.choose([0] as Array[int], [] as Array[int]) if run.state.hand.gadgets.size() < GadgetHand.LIMIT else run.state.hand.choose([] as Array[int])
	assert_true(legal_turns >= 40, "the fuzz exercised real turns (%d legal)" % legal_turns)
	assert_true(refused_turns >= 20, "and refused ones (%d)" % refused_turns)
