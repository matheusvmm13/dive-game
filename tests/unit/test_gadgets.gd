extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


func _holding(gadget_id: String, graph: TrenchGraph = null, depth: int = 5) -> TurnResolver:
	var tr := Factory.resolver_on(graph if graph != null else Factory.straight(12), depth)
	tr.run.hand.add(gadget_id)
	return tr


func _use(tr: TurnResolver, gadget_id: String, target: GadgetTarget = GadgetTarget.new()) -> bool:
	return tr.use_gadget(gadget_id, target)


# --- shared rules ----------------------------------------------------------

func test_a_gadget_must_be_in_the_hand_and_is_burned_on_use():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	assert_false(_use(tr, Gadgets.SPARE_O2_CANISTER), "not held")
	assert_true(_use(tr, Gadgets.REVERSE_GEAR))
	assert_false(tr.run.hand.has(Gadgets.REVERSE_GEAR))


func test_only_one_gadget_per_turn_until_the_turn_ends():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	assert_true(_use(tr, Gadgets.REVERSE_GEAR))
	assert_false(_use(tr, Gadgets.SPARE_O2_CANISTER), "second gadget this turn")
	assert_true(tr.run.hand.has(Gadgets.SPARE_O2_CANISTER), "refused use does not burn it")
	tr.end_turn()
	assert_true(_use(tr, Gadgets.SPARE_O2_CANISTER))


func test_gadgets_cannot_be_used_once_the_dive_is_over():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	tr.resolve_arrival_at_sub()
	assert_false(_use(tr, Gadgets.REVERSE_GEAR))


func test_an_illegal_target_does_not_burn_the_gadget_or_use_the_turn():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_false(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(5)))
	assert_true(tr.run.hand.has(Gadgets.CONVEYOR_CLUTCH))
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(3)), "turn was not consumed")


# --- 1 Conveyor Clutch -----------------------------------------------------

func test_clutch_slides_a_card_two_slots_right_shifting_the_others_left():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(1)))
	assert_eq(tr.conveyor.slot_names(), [REB, SALV, TOW, SONAR, PROPS])


func test_clutch_is_clamped_at_slot_five():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(4)))
	assert_eq(tr.conveyor.slot_names(), [TOW, REB, SALV, PROPS, SONAR])


func test_clutch_rockets_salvage_from_slot_three_to_five():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(3)))
	assert_eq(tr.conveyor.slots[4], SALV)


func test_clutch_refuses_slot_five_and_out_of_range_slots():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	for slot in [0, 5, 6, -1]:
		assert_false(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(slot)), "slot %d" % slot)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


# --- 2 Reverse Gear --------------------------------------------------------

func test_reverse_gear_swaps_slots_one_and_five():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	assert_true(_use(tr, Gadgets.REVERSE_GEAR))
	assert_eq(tr.conveyor.slot_names(), [PROPS, REB, SALV, SONAR, TOW])


# --- 3 Ballast Balloon -----------------------------------------------------

func test_ballast_balloon_zeroes_weight_and_oxygen_drain_for_the_dive_but_keeps_the_points():
	var monolith := Treasure.of_tier(4, 22)
	var tr := _holding(Gadgets.BALLAST_BALLOON)
	tr.set_carried([monolith] as Array[Treasure])
	assert_eq(tr.total_weight(), 2)
	assert_eq(tr.turn_o2_drain(), 3)
	assert_true(_use(tr, Gadgets.BALLAST_BALLOON, GadgetTarget.of_treasure(monolith)))
	assert_eq(tr.total_weight(), 0)
	assert_eq(tr.turn_o2_drain(), 1)
	assert_eq(monolith.points, 22, "still scores in full")
	tr.start_dive()
	assert_eq(monolith.weight, 2, "the effect ends with the dive")
	assert_false(monolith.o2_free)


func test_ballast_balloon_needs_a_carried_treasure():
	var tr := _holding(Gadgets.BALLAST_BALLOON)
	assert_false(_use(tr, Gadgets.BALLAST_BALLOON))
	assert_false(_use(tr, Gadgets.BALLAST_BALLOON, GadgetTarget.of_treasure(Treasure.of_tier(1, 3))))
	assert_true(tr.run.hand.has(Gadgets.BALLAST_BALLOON))


# --- 4 Hydro-Anchor --------------------------------------------------------

func _trench_with_current(depth: int, direction: int, strength: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.with_current(direction, strength) if d == depth else TrenchTile.plain())
	return g


func test_hydro_anchor_flips_a_current_within_four_rows():
	var g := _trench_with_current(6, Direction.DOWN, 2)
	var tr := _holding(Gadgets.HYDRO_ANCHOR, g, 3)
	var tile := g.tile_at(6, [])
	assert_true(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(tile)))
	assert_eq(tile.current_dir, Direction.UP)
	assert_eq(tile.current_strength, 2)


func test_a_flipped_current_pushes_the_other_way_until_the_next_dive():
	var g := _trench_with_current(6, Direction.DOWN, 2)
	var tr := _holding(Gadgets.HYDRO_ANCHOR, g, 6)
	var tile := g.tile_at(6, [])
	assert_true(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(tile)))
	tr.resolve_environment()
	assert_eq(tr.depth, 4, "now an up-current")
	tr.start_dive()
	assert_eq(tile.current_dir, Direction.DOWN, "restored for the next dive")


func test_hydro_anchor_refuses_distant_tiles_and_tiles_without_a_current():
	var g := _trench_with_current(10, Direction.DOWN, 1)
	var tr := _holding(Gadgets.HYDRO_ANCHOR, g, 5)
	assert_false(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(g.tile_at(10, []))), "5 rows away")
	assert_false(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(g.tile_at(4, []))), "no current there")
	assert_false(_use(tr, Gadgets.HYDRO_ANCHOR))
	assert_eq(g.tile_at(10, []).current_dir, Direction.DOWN)


func test_hydro_anchor_reaches_the_other_fork_lane():
	var current := TrenchTile.with_current(Direction.DOWN, 2)
	var right: Array[TrenchTile] = [TrenchTile.plain(), current]
	var g := Factory.with_fork(2, Factory.tiles(2), right, 1)
	var tr := _holding(Gadgets.HYDRO_ANCHOR, g, 3)
	assert_true(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(current)))
	assert_eq(current.current_dir, Direction.UP)


# --- 5 Thermal Siphon ------------------------------------------------------

func _trench_with_vent(depth: int) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.vent() if d == depth else TrenchTile.plain())
	return g


func test_thermal_siphon_on_a_vent_gives_four_o2_even_when_dormant():
	var g := _trench_with_vent(5)
	var tr := _holding(Gadgets.THERMAL_SIPHON, g, 5)
	g.tile_at(5, []).vent_dormant = true
	tr.o2 = 10
	assert_true(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.o2, 14)


func test_thermal_siphon_works_next_to_a_vent_and_caps_at_max_oxygen():
	var tr := _holding(Gadgets.THERMAL_SIPHON, _trench_with_vent(5), 4)
	tr.o2 = 23
	assert_true(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.o2, 25)


func test_thermal_siphon_needs_a_vent_within_one_row():
	var tr := _holding(Gadgets.THERMAL_SIPHON, _trench_with_vent(5), 3)
	tr.o2 = 10
	assert_false(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.o2, 10)


func test_thermal_siphon_adds_no_temp_weight_and_leaves_the_vent_alone():
	var g := _trench_with_vent(5)
	var tr := _holding(Gadgets.THERMAL_SIPHON, g, 5)
	assert_true(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.next_turn_temp_weight, 0)
	assert_eq(tr.temp_weight, 0)
	assert_false(g.tile_at(5, []).vent_dormant, "an active vent stays active")


# --- 6 Spare O2 Canister ---------------------------------------------------

func test_spare_canister_restores_five_oxygen_capped():
	var tr := _holding(Gadgets.SPARE_O2_CANISTER)
	tr.o2 = 12
	assert_true(_use(tr, Gadgets.SPARE_O2_CANISTER))
	assert_eq(tr.o2, 17)
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	tr.end_turn()
	tr.o2 = 23
	assert_true(_use(tr, Gadgets.SPARE_O2_CANISTER))
	assert_eq(tr.o2, 25)


func test_spare_canister_clutch_bonus_gives_a_battery_at_six_oxygen_or_less():
	var low := _holding(Gadgets.SPARE_O2_CANISTER)
	low.o2 = 6
	assert_true(_use(low, Gadgets.SPARE_O2_CANISTER))
	assert_eq(low.conveyor.batteries, 1)
	var safe := _holding(Gadgets.SPARE_O2_CANISTER)
	safe.o2 = 7
	assert_true(_use(safe, Gadgets.SPARE_O2_CANISTER))
	assert_eq(safe.conveyor.batteries, 0)


# --- 7 Magnetic Grapple ----------------------------------------------------

func _trench_with_loot(depth: int, loot: Treasure) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, 13):
		g.add_row(TrenchTile.with_treasure(loot) if d == depth else TrenchTile.plain())
	return g


func test_grapple_pulls_any_tier_from_a_tile_within_two_rows():
	var relic := Treasure.of_tier(4, 24)
	var g := _trench_with_loot(6, relic)
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, g, 4)
	assert_true(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(g.tile_at(6, []))))
	assert_eq(tr.carried, [relic] as Array[Treasure])
	assert_true(g.tile_at(6, []).empty_sand)


func test_grapple_refuses_far_or_empty_tiles():
	var relic := Treasure.of_tier(4, 24)
	var g := _trench_with_loot(8, relic)
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, g, 4)
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(g.tile_at(8, []))), "four rows away")
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(g.tile_at(5, []))), "nothing there")
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE))
	assert_true(tr.carried.is_empty())


func test_grapple_snipes_a_risky_lane_relic_from_the_safe_lane():
	var relic := Treasure.of_tier(4, 24)
	var right: Array[TrenchTile] = [TrenchTile.with_treasure(relic), TrenchTile.plain()]
	var g := Factory.with_fork(2, Factory.tiles(2), right, 1)
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, g, 3)
	assert_true(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(right[0])))
	assert_eq(tr.carried, [relic] as Array[Treasure])


func test_grapple_counts_as_the_first_grab_for_the_salvage_magnet():
	var relic := Treasure.of_tier(4, 24)
	var g := _trench_with_loot(5, relic)
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, g, 5)
	tr.run.gear.append(PassiveGear.SALVAGE_MAGNET)
	assert_true(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(g.tile_at(5, []))))
	assert_true(relic.weightless)


# --- 8 Emergency Overclock -------------------------------------------------

func test_overclock_trades_two_oxygen_for_two_batteries():
	var tr := _holding(Gadgets.EMERGENCY_OVERCLOCK)
	tr.o2 = 10
	assert_true(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq(tr.o2, 8)
	assert_eq(tr.conveyor.batteries, 2)


func test_overclock_needs_at_least_three_oxygen_so_one_remains():
	var tr := _holding(Gadgets.EMERGENCY_OVERCLOCK)
	tr.o2 = 2
	assert_false(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq(tr.o2, 2)
	assert_eq(tr.conveyor.batteries, 0)
	tr.o2 = 3
	assert_true(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq(tr.o2, 1)


func test_overclock_batteries_respect_the_wallet_cap():
	var tr := _holding(Gadgets.EMERGENCY_OVERCLOCK)
	tr.conveyor.batteries = 4
	assert_true(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq(tr.conveyor.batteries, 5)
