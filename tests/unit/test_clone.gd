extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


## A busy trench: a fork, flags of every kind set, loot, a stack.
func _busy_graph() -> TrenchGraph:
	var g := Factory.straight(2)
	var loot := TrenchTile.with_treasure(Treasure.of_tier(3, 13))
	loot.revealed = true
	loot.treasures[0].weightless = true
	g.add_row(loot)
	var current := TrenchTile.with_current(Direction.DOWN, 2)
	current.flip_current()
	var vent := TrenchTile.vent()
	vent.vent_dormant = true
	var left: Array[TrenchTile] = [current, vent]
	var cache := TrenchTile.plain()
	cache.has_gadget_cache = true
	var right: Array[TrenchTile] = [cache, TrenchTile.empty()]
	g.add_fork(left, right)
	g.add_row(TrenchTile.plain())
	g.deposit_ruin_stack([Treasure.of_tier(4, 22), Treasure.of_tier(2, 8)] as Array[Treasure])
	return g


func test_treasure_clone_copies_every_field_into_a_distinct_object():
	var t := Treasure.of_tier(4, 22)
	t.weightless = true
	t.o2_free = true
	t.drain_exempt_this_turn = true
	var c := t.clone()
	assert_not_same(c, t)
	assert_eq([c.tier, c.points, c.weight, c.o2_penalty, c.weightless, c.o2_free, c.drain_exempt_this_turn],
		[4, 22, 2, 2, true, true, true])


func test_graph_clone_has_identical_state_but_no_shared_tiles():
	var g := _busy_graph()
	var c := g.clone()
	assert_eq(Factory.tile_state(c, [ForkBlock.LEFT]), Factory.tile_state(g, [ForkBlock.LEFT]))
	assert_eq(c.fork_count(), 1)
	assert_eq(c.length([ForkBlock.RIGHT]), g.length([ForkBlock.RIGHT]))
	assert_not_same(c.tile_at(3, [ForkBlock.LEFT]), g.tile_at(3, [ForkBlock.LEFT]))


func test_changing_a_clone_never_touches_the_original():
	var g := _busy_graph()
	var before := Factory.tile_state(g, [ForkBlock.LEFT])
	var c := g.clone()
	var tile := c.tile_at(3, [ForkBlock.LEFT])
	tile.take(tile.top_treasure())
	c.tile_at(4, [ForkBlock.LEFT]).flip_current()
	c.collapse()
	c.reactivate_vents()
	assert_eq(Factory.tile_state(g, [ForkBlock.LEFT]), before)


func test_flat_tile_indices_are_stable_and_survive_cloning():
	var g := _busy_graph()
	var flat := g.flat_tiles()
	# 3 singles, then left lane (2), right lane (2), then 1 single and the stack.
	assert_eq(flat.size(), 3 + 2 + 2 + 1 + 1)
	for i in flat.size():
		assert_eq(g.tile_index(flat[i]), i)
	var c := g.clone()
	for i in flat.size():
		assert_eq(c.tile_index(c.flat_tiles()[i]), i)
	assert_eq(g.tile_index(TrenchTile.plain()), -1, "not part of this trench")


func test_conveyor_clone_is_independent():
	var c := ConveyorState.new()
	c.reset_to_dive_default()
	c.batteries = 3
	var d := c.clone()
	assert_eq(d.slot_names(), c.slot_names())
	assert_eq(d.batteries, 3)
	d.play_card(5)
	d.batteries = 0
	assert_eq(c.slot_names(), ConveyorState.DEFAULT_ORDER)
	assert_eq(c.batteries, 3)


func test_hand_clone_keeps_gadgets_and_pending_offers_separately():
	var hand := GadgetHand.new()
	hand.add(Gadgets.REVERSE_GEAR)
	hand.offer([Gadgets.HYDRO_ANCHOR, Gadgets.BALLAST_BALLOON] as Array[String], 1)
	var c := hand.clone()
	assert_eq(c.gadgets, hand.gadgets)
	assert_eq(c.current_offer(), hand.current_offer())
	c.choose([0] as Array[int])
	c.remove(Gadgets.REVERSE_GEAR)
	assert_true(hand.has(Gadgets.REVERSE_GEAR))
	assert_true(hand.has_pending_offer())


func test_run_state_clone_is_independent():
	var state := RunState.new()
	state.banked_points = 20
	state.dive_number = 2
	state.card_levels[ConveyorState.ID_TOW] = 2
	state.gear.append(PassiveGear.AUX_O2_TANK)
	state.hand.add(Gadgets.REVERSE_GEAR)
	var c := state.clone()
	assert_eq([c.banked_points, c.dive_number, c.level_of(ConveyorState.ID_TOW), c.has_gear(PassiveGear.AUX_O2_TANK), c.hand.has(Gadgets.REVERSE_GEAR)],
		[20, 2, 2, true, true])
	c.banked_points = 0
	c.card_levels.clear()
	c.gear.clear()
	c.hand.remove(Gadgets.REVERSE_GEAR)
	assert_eq(state.banked_points, 20)
	assert_eq(state.level_of(ConveyorState.ID_TOW), 2)
	assert_true(state.has_gear(PassiveGear.AUX_O2_TANK))
	assert_true(state.hand.has(Gadgets.REVERSE_GEAR))


func _busy_resolver() -> TurnResolver:
	var tr := Factory.resolver_on(_busy_graph(), 3)
	tr.set_carried([Treasure.of_tier(2, 8), Treasure.of_tier(3, 12)] as Array[Treasure])
	tr.o2 = 17
	tr.temp_weight = 1
	tr.conveyor.batteries = 2
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	tr.run.card_levels[ConveyorState.ID_SONAR] = 2
	return tr


func test_resolver_clone_matches_the_original_exactly():
	var tr := _busy_resolver()
	var c := DiveClone.of(tr)
	assert_eq(Factory.fingerprint(c), Factory.fingerprint(tr))
	assert_not_same(c.carried[0], tr.carried[0])
	assert_not_same(c.trench, tr.trench)
	assert_not_same(c.run.hand, tr.run.hand)
	assert_eq(c.run.level_of(ConveyorState.ID_SONAR), 2)


func test_playing_on_a_clone_leaves_the_original_untouched():
	var tr := _busy_resolver()
	var before := Factory.fingerprint(tr)
	var c := DiveClone.of(tr)
	c.depth = 1 # a plain tile, so the drop is legal
	assert_true(c.play_salvage(3, 0, false, [c.carried[0]] as Array[Treasure]))
	assert_true(c.use_gadget(Gadgets.SPARE_O2_CANISTER))
	c.resolve_environment()
	c.apply_oxygen_drain()
	assert_ne(Factory.fingerprint(c), before)
	assert_eq(Factory.fingerprint(tr), before)


func test_a_clone_does_not_notify_the_originals_listeners():
	var tr := _busy_resolver()
	var heard := []
	tr.gadgets_drawn.connect(func(d, k): heard.append([d, k]))
	tr.tiles_revealed.connect(func(tiles): heard.append(tiles.size()))
	var c := DiveClone.of(tr)
	assert_true(c.play_sonar(4, 0)) # S=4 L2 draws gadgets
	assert_eq(heard, [])
