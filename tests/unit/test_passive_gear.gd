extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _intermission_state(points: int) -> RunState:
	var state := RunState.new()
	state.dive_number = 1
	state.banked_points = points
	return state


func test_gear_costs_match_the_gdd_table():
	assert_eq(PassiveGear.COSTS[PassiveGear.TITANIUM_FINS], 8)
	assert_eq(PassiveGear.COSTS[PassiveGear.AUX_O2_TANK], 10)
	assert_eq(PassiveGear.COSTS[PassiveGear.CAPACITOR_HARNESS], 8)
	assert_eq(PassiveGear.COSTS[PassiveGear.PRESSURE_EXOSUIT], 12)
	assert_eq(PassiveGear.COSTS[PassiveGear.SALVAGE_MAGNET], 14)
	assert_eq(PassiveGear.COSTS.size(), 5)


func test_buying_gear_spends_points_and_owns_it_for_the_rest_of_the_run():
	var state := _intermission_state(20)
	assert_true(Shop.buy_gear(state, PassiveGear.AUX_O2_TANK))
	assert_eq(state.banked_points, 10)
	assert_true(state.has_gear(PassiveGear.AUX_O2_TANK))


func test_gear_purchase_is_refused_when_unaffordable_owned_unknown_or_shop_closed():
	var poor := _intermission_state(7)
	assert_false(Shop.buy_gear(poor, PassiveGear.TITANIUM_FINS))
	var rich := _intermission_state(100)
	assert_true(Shop.buy_gear(rich, PassiveGear.TITANIUM_FINS))
	assert_false(Shop.buy_gear(rich, PassiveGear.TITANIUM_FINS), "already owned")
	assert_false(Shop.buy_gear(rich, "GoldPlating"))
	assert_eq(rich.banked_points, 92)
	var closed := RunState.new()
	closed.banked_points = 100
	assert_false(Shop.buy_gear(closed, PassiveGear.TITANIUM_FINS))


func test_each_intermission_offers_three_distinct_gear_items_not_yet_owned():
	var state := _intermission_state(0)
	state.gear.append(PassiveGear.SALVAGE_MAGNET)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var offers := Shop.gear_offers(state, rng)
	assert_eq(offers.size(), 3)
	var distinct := {}
	for id in offers:
		distinct[id] = true
		assert_false(state.has_gear(id))
		assert_true(PassiveGear.COSTS.has(id))
	assert_eq(distinct.size(), 3)


func test_offers_are_deterministic_for_a_seed_and_shrink_when_little_is_left():
	var state := _intermission_state(0)
	var a := RandomNumberGenerator.new()
	a.seed = 99
	var b := RandomNumberGenerator.new()
	b.seed = 99
	assert_eq(Shop.gear_offers(state, a), Shop.gear_offers(state, b))
	for id in [PassiveGear.TITANIUM_FINS, PassiveGear.AUX_O2_TANK, PassiveGear.CAPACITOR_HARNESS, PassiveGear.PRESSURE_EXOSUIT]:
		state.gear.append(id)
	assert_eq(Shop.gear_offers(state, a), [PassiveGear.SALVAGE_MAGNET] as Array[String])


func test_titanium_fins_cut_one_weight_for_propellers_movement_only():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	tr.set_carried(Factory.weighted(2))
	tr.run.gear.append(PassiveGear.TITANIUM_FINS)
	assert_eq(tr.total_weight(), 2, "load itself is unchanged")
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 4), "S=5, W=2-1 -> 4 tiles")
	assert_eq(tr.depth, 9)


func test_titanium_fins_never_push_weight_below_zero():
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	tr.run.gear.append(PassiveGear.TITANIUM_FINS)
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 5))


func test_aux_o2_tank_raises_starting_and_max_oxygen_to_29():
	var tr := Factory.resolver_on(Factory.straight(24), 0)
	tr.run.gear.append(PassiveGear.AUX_O2_TANK)
	tr.start_dive()
	assert_eq(tr.max_o2(), 29)
	assert_eq(tr.o2, 29)


func test_aux_tank_raises_the_vent_cap():
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.vent())
	var tr := Factory.resolver_on(g, 1)
	tr.run.gear.append(PassiveGear.AUX_O2_TANK)
	tr.o2 = 28
	tr.resolve_environment()
	assert_eq(tr.o2, 29)


func test_capacitor_harness_tops_batteries_up_to_two_at_dive_start():
	var tr := Factory.resolver_on(Factory.straight(24), 0)
	tr.run.gear.append(PassiveGear.CAPACITOR_HARNESS)
	tr.conveyor.batteries = 0
	tr.start_dive()
	assert_eq(tr.conveyor.batteries, 2)
	tr.conveyor.batteries = 4
	tr.start_dive()
	assert_eq(tr.conveyor.batteries, 4, "carryover above 2 is kept")


func test_pressure_exosuit_halves_the_penalty_of_tier_three_and_four_only():
	var tr := Factory.resolver_on(Factory.straight(24), 0)
	var haul: Array[Treasure] = [Treasure.of_tier(2, 8), Treasure.of_tier(3, 13), Treasure.of_tier(4, 20)]
	tr.set_carried(haul)
	assert_eq(tr.turn_o2_drain(), 1 + 1 + 2 + 2)
	tr.run.gear.append(PassiveGear.PRESSURE_EXOSUIT)
	assert_eq(tr.turn_o2_drain(), 1 + 1 + 1 + 1)


func test_salvage_magnet_makes_the_first_grab_each_dive_weightless():
	var g := TrenchGraph.new()
	for _i in 2:
		g.add_row(TrenchTile.with_treasure(Treasure.of_tier(4, 20)))
	var tr := Factory.resolver_on(g, 1)
	tr.run.gear.append(PassiveGear.SALVAGE_MAGNET)
	tr.conveyor.batteries = 2
	assert_true(tr.play_salvage(3, 1, true))
	assert_eq(tr.total_weight(), 0, "tier 4 weighs 2 but the first grab is free")
	tr.depth = 2
	tr.conveyor.slots = [
		ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR,
		ConveyorState.ID_SALVAGE, ConveyorState.ID_PROPELLERS,
	] as Array[String]
	assert_true(tr.play_salvage(4, 0, true), "S=4 lifts the second tier 4")
	assert_eq(tr.total_weight(), 2, "only the first grab is weightless")


func test_salvage_magnet_resets_every_dive():
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.with_treasure(Treasure.of_tier(4, 20)))
	var tr := Factory.resolver_on(g, 1)
	tr.run.gear.append(PassiveGear.SALVAGE_MAGNET)
	tr.conveyor.batteries = 1
	tr.play_salvage(3, 1, true)
	tr.start_dive()
	tr.depth = 1
	var fresh := TrenchTile.with_treasure(Treasure.of_tier(4, 22))
	g.segments = [fresh]
	tr.conveyor.batteries = 1
	assert_true(tr.play_salvage(3, 1, true))
	assert_eq(tr.total_weight(), 0)


func test_hot_swap_on_a_one_treasure_stack_keeps_it_a_stack():
	var stored := Treasure.of_tier(3, 14)
	var g := Factory.straight(1)
	g.deposit_ruin_stack([stored] as Array[Treasure])
	var tr := Factory.resolver_on(g, 2)
	tr.run.card_levels[ConveyorState.ID_SALVAGE] = 2
	var mine := Treasure.of_tier(1, 3)
	tr.set_carried([mine] as Array[Treasure])
	assert_true(tr.play_salvage(3, 0, true, [mine] as Array[Treasure]))
	assert_true(g.tile_at(2, []).is_ruin_stack)
	assert_eq(g.tile_at(2, []).treasures, [mine] as Array[Treasure])


func test_dive_effects_live_on_the_treasure_and_reset_for_the_next_dive():
	var prize := Treasure.of_tier(4, 20)
	var g := TrenchGraph.new()
	g.add_row(TrenchTile.with_treasure(prize))
	g.add_row(TrenchTile.plain())
	var tr := Factory.resolver_on(g, 1)
	tr.run.gear.append(PassiveGear.SALVAGE_MAGNET)
	tr.conveyor.batteries = 1
	assert_true(tr.play_salvage(3, 1, true))
	assert_true(prize.weightless, "Magnet marks the treasure itself")
	tr.depth = 2
	tr.conveyor.slots = [
		ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SONAR,
		ConveyorState.ID_SALVAGE, ConveyorState.ID_PROPELLERS,
	] as Array[String]
	assert_true(tr.play_salvage(4, 0, false, [prize] as Array[Treasure]))
	prize.o2_free = true
	tr.start_dive()
	assert_false(prize.weightless, "even loot lying on a tile is reset")
	assert_false(prize.o2_free)
