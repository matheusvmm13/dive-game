extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


func _holding(gadget_id: String, spec: String = "............", depth: int = 5) -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	tr.start_dive()
	tr.depth = depth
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


func test_only_one_gadget_per_turn_until_the_next_turn_begins():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	assert_true(_use(tr, Gadgets.REVERSE_GEAR))
	assert_false(_use(tr, Gadgets.SPARE_O2_CANISTER), "second gadget this turn")
	assert_true(tr.run.hand.has(Gadgets.SPARE_O2_CANISTER), "refused use does not burn it")
	tr.begin_turn()
	assert_true(_use(tr, Gadgets.SPARE_O2_CANISTER))


func test_gadgets_cannot_be_used_once_the_dive_is_over():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	tr.extracted = true
	assert_false(_use(tr, Gadgets.REVERSE_GEAR))


func test_an_illegal_target_does_not_burn_the_gadget_or_use_the_turn():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_false(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(5)))
	assert_true(tr.run.hand.has(Gadgets.CONVEYOR_CLUTCH))
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(3)), "turn was not consumed")


# --- Conveyor Clutch ---------------------------------------------------------

func test_clutch_slides_a_card_two_slots_right_shifting_the_others_left():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(1)))
	assert_eq(tr.conveyor.slot_names(), [REB, SALV, TOW, SONAR, PROPS])


func test_clutch_is_clamped_at_slot_five():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(4)))
	assert_eq(tr.conveyor.slot_names(), [TOW, REB, SALV, PROPS, SONAR])


func test_clutch_refuses_slot_five_and_out_of_range_slots():
	var tr := _holding(Gadgets.CONVEYOR_CLUTCH)
	for slot in [0, 5, 6, -1]:
		assert_false(_use(tr, Gadgets.CONVEYOR_CLUTCH, GadgetTarget.of_slot(slot)), "slot %d" % slot)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


# --- Reverse Gear ------------------------------------------------------------

func test_reverse_gear_swaps_slots_one_and_five():
	var tr := _holding(Gadgets.REVERSE_GEAR)
	assert_true(_use(tr, Gadgets.REVERSE_GEAR))
	assert_eq(tr.conveyor.slot_names(), [PROPS, REB, SALV, SONAR, TOW])


# --- Ballast Balloon ---------------------------------------------------------

func test_ballast_balloon_zeroes_weight_and_oxygen_drain_for_the_dive_but_keeps_the_points():
	var monolith := Treasure.of_dots(5, 22)
	var tr := _holding(Gadgets.BALLAST_BALLOON)
	tr.set_carried([monolith] as Array[Treasure])
	assert_eq(tr.carried_weight(), 1)
	assert_eq(tr.next_turn_drain(), 2)
	assert_true(_use(tr, Gadgets.BALLAST_BALLOON, GadgetTarget.of_treasure(monolith)))
	assert_eq(tr.carried_weight(), 0)
	assert_eq(tr.next_turn_drain(), 1)
	assert_eq(monolith.points, 22, "still scores in full")
	tr.start_dive()
	assert_false(monolith.o2_free, "the effect ends with the dive")
	assert_false(monolith.weightless)


func test_ballast_balloon_needs_a_carried_treasure():
	var tr := _holding(Gadgets.BALLAST_BALLOON)
	assert_false(_use(tr, Gadgets.BALLAST_BALLOON))
	assert_false(_use(tr, Gadgets.BALLAST_BALLOON, GadgetTarget.of_treasure(Treasure.of_dots(1, 3))))
	assert_true(tr.run.hand.has(Gadgets.BALLAST_BALLOON))


# --- Hydro-Anchor ------------------------------------------------------------

func test_hydro_anchor_flips_a_current_within_four_tiles():
	var tr := _holding(Gadgets.HYDRO_ANCHOR, ".....>......", 3)
	var tile := tr.trench.tile_at(6)
	assert_true(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(tile)))
	assert_eq(tile.current_dir, Direction.UP)


func test_a_flipped_current_pushes_the_other_way_until_the_next_dive():
	var tr := _holding(Gadgets.HYDRO_ANCHOR, ".....>......", 6)
	var tile := tr.trench.tile_at(6)
	assert_true(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(tile)))
	tr.resolve_tiles()
	assert_eq(tr.depth, 5, "now an up-current")
	tr.start_dive()
	assert_eq(tile.current_dir, Direction.DOWN, "restored for the next dive")


func test_hydro_anchor_refuses_distant_tiles_and_tiles_without_a_current():
	var tr := _holding(Gadgets.HYDRO_ANCHOR, ".........>..", 4)
	assert_false(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(tr.trench.tile_at(10))), "6 tiles away")
	assert_false(_use(tr, Gadgets.HYDRO_ANCHOR, GadgetTarget.of_tile(tr.trench.tile_at(3))), "no current")
	assert_false(_use(tr, Gadgets.HYDRO_ANCHOR))
	assert_eq(tr.trench.tile_at(10).current_dir, Direction.DOWN)


# --- Thermal Siphon ----------------------------------------------------------

func test_thermal_siphon_on_a_vent_gives_four_oxygen():
	var tr := _holding(Gadgets.THERMAL_SIPHON, "....v.......", 5)
	tr.o2 = 10
	assert_true(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.o2, 14)


func test_thermal_siphon_works_next_to_a_vent_and_caps_at_max_oxygen():
	var tr := _holding(Gadgets.THERMAL_SIPHON, "....v.......", 4)
	tr.o2 = 23
	assert_true(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.o2, 25)


func test_thermal_siphon_needs_a_vent_within_one_tile():
	var tr := _holding(Gadgets.THERMAL_SIPHON, "....v.......", 2)
	tr.o2 = 10
	assert_false(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.o2, 10)


func test_thermal_siphon_adds_no_weight_penalty():
	var tr := _holding(Gadgets.THERMAL_SIPHON, "....v.......", 5)
	assert_true(_use(tr, Gadgets.THERMAL_SIPHON))
	assert_eq(tr.weight_penalty_next, 0)


# --- Spare O2 Canister -------------------------------------------------------

func test_spare_canister_restores_five_oxygen_capped():
	var tr := _holding(Gadgets.SPARE_O2_CANISTER)
	tr.o2 = 12
	assert_true(_use(tr, Gadgets.SPARE_O2_CANISTER))
	assert_eq(tr.o2, 17)
	tr.run.hand.add(Gadgets.SPARE_O2_CANISTER)
	tr.begin_turn()
	tr.o2 = 23
	assert_true(_use(tr, Gadgets.SPARE_O2_CANISTER))
	assert_eq(tr.o2, 25)


func test_spare_canister_clutch_bonus_gives_a_battery_at_six_oxygen_or_less():
	var low := _holding(Gadgets.SPARE_O2_CANISTER)
	low.o2 = 6
	assert_true(_use(low, Gadgets.SPARE_O2_CANISTER))
	assert_eq(low.conveyor.power_cells, 1)
	var safe := _holding(Gadgets.SPARE_O2_CANISTER)
	safe.o2 = 7
	assert_true(_use(safe, Gadgets.SPARE_O2_CANISTER))
	assert_eq(safe.conveyor.power_cells, 0)


# --- Magnetic Grapple --------------------------------------------------------

func test_grapple_pulls_any_dot_level_from_a_tile_within_two_tiles():
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, "....5.......", 3)
	var tile := tr.trench.tile_at(5)
	var relic := tile.treasures[0]
	assert_true(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(tile)))
	assert_eq(tr.carried, [relic] as Array[Treasure])
	assert_true(tile.is_empty_sand())


func test_grapple_refuses_far_or_empty_tiles_or_a_full_backpack():
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, ".......5....", 3)
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(tr.trench.tile_at(8))), "five tiles away")
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(tr.trench.tile_at(4))), "nothing there")
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE))
	var full := _holding(Gadgets.MAGNETIC_GRAPPLE, "....5.......", 4)
	full.set_carried(Factory.loot(3))
	assert_false(_use(full, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(full.trench.tile_at(5))))
	assert_true(full.run.hand.has(Gadgets.MAGNETIC_GRAPPLE))


func test_grapple_leaves_the_ruin_stack_alone():
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, "....", 3)
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(1, 2)]
	tr.trench.deposit_ruin_stack(loot)
	assert_false(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(tr.trench.tile_at(4))))


func test_grapple_counts_as_the_first_pickup_for_the_salvage_magnet():
	var tr := _holding(Gadgets.MAGNETIC_GRAPPLE, "....5.......", 5)
	tr.run.modules.append(SuitModules.SALVAGE_MAGNET)
	assert_true(_use(tr, Gadgets.MAGNETIC_GRAPPLE, GadgetTarget.of_tile(tr.trench.tile_at(5))))
	assert_true(tr.carried[0].weightless)


# --- Emergency Overclock -----------------------------------------------------

func test_overclock_trades_two_oxygen_for_two_batteries():
	var tr := _holding(Gadgets.EMERGENCY_OVERCLOCK)
	tr.o2 = 10
	assert_true(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq([tr.o2, tr.conveyor.power_cells], [8, 2])


func test_overclock_needs_at_least_three_oxygen_so_one_remains():
	var tr := _holding(Gadgets.EMERGENCY_OVERCLOCK)
	tr.o2 = 2
	assert_false(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq([tr.o2, tr.conveyor.power_cells], [2, 0])
	tr.o2 = 3
	assert_true(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq(tr.o2, 1)


func test_overclock_batteries_respect_the_cap_of_three():
	var tr := _holding(Gadgets.EMERGENCY_OVERCLOCK)
	tr.conveyor.power_cells = 2
	assert_true(_use(tr, Gadgets.EMERGENCY_OVERCLOCK))
	assert_eq(tr.conveyor.power_cells, 3)
