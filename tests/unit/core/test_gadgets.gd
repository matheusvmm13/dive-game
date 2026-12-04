extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const TOW := ConveyorState.ID_TOW
const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const SONAR := ConveyorState.ID_SONAR
const PROPS := ConveyorState.ID_PROPELLERS


func _holding(tool_id: String, spec: String = "............", depth: int = 5) -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	tr.start_dive()
	tr.depth = depth
	tr.run.hand.add(tool_id)
	return tr


func _use(tr: TurnResolver, tool_id: String, target: ToolTarget = ToolTarget.new()) -> bool:
	return tr.use_tool(tool_id, target)


# --- shared rules ----------------------------------------------------------

func test_a_gadget_must_be_in_the_hand_and_is_burned_on_use():
	var tr := _holding(Tools.REVERSE_GEAR)
	assert_false(_use(tr, Tools.SPARE_TANK), "not held")
	assert_true(_use(tr, Tools.REVERSE_GEAR))
	assert_false(tr.run.hand.has(Tools.REVERSE_GEAR))


func test_only_one_gadget_per_turn_until_the_next_turn_begins():
	var tr := _holding(Tools.REVERSE_GEAR)
	tr.run.hand.add(Tools.SPARE_TANK)
	assert_true(_use(tr, Tools.REVERSE_GEAR))
	assert_false(_use(tr, Tools.SPARE_TANK), "second tool this turn")
	assert_true(tr.run.hand.has(Tools.SPARE_TANK), "refused use does not burn it")
	tr.begin_turn()
	assert_true(_use(tr, Tools.SPARE_TANK))


func test_gadgets_cannot_be_used_once_the_dive_is_over():
	var tr := _holding(Tools.REVERSE_GEAR)
	tr.extracted = true
	assert_false(_use(tr, Tools.REVERSE_GEAR))


func test_an_illegal_target_does_not_burn_the_gadget_or_use_the_turn():
	var tr := _holding(Tools.CONVEYOR_CLUTCH)
	assert_false(_use(tr, Tools.CONVEYOR_CLUTCH, ToolTarget.of_slot(5)))
	assert_true(tr.run.hand.has(Tools.CONVEYOR_CLUTCH))
	assert_true(_use(tr, Tools.CONVEYOR_CLUTCH, ToolTarget.of_slot(3)), "turn was not consumed")


# --- Conveyor Clutch ---------------------------------------------------------

func test_clutch_slides_a_card_two_slots_right_shifting_the_others_left():
	var tr := _holding(Tools.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Tools.CONVEYOR_CLUTCH, ToolTarget.of_slot(1)))
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([REB, SALV, TOW, SONAR, PROPS]))


func test_clutch_is_clamped_at_slot_five():
	var tr := _holding(Tools.CONVEYOR_CLUTCH)
	assert_true(_use(tr, Tools.CONVEYOR_CLUTCH, ToolTarget.of_slot(4)))
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([TOW, REB, SALV, PROPS, SONAR]))


func test_clutch_refuses_slot_five_and_out_of_range_slots():
	var tr := _holding(Tools.CONVEYOR_CLUTCH)
	for slot in [0, 5, 6, -1]:
		assert_false(_use(tr, Tools.CONVEYOR_CLUTCH, ToolTarget.of_slot(slot)), "slot %d" % slot)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER))


# --- Reverse Gear ------------------------------------------------------------

func test_reverse_gear_swaps_slots_one_and_five():
	var tr := _holding(Tools.REVERSE_GEAR)
	assert_true(_use(tr, Tools.REVERSE_GEAR))
	assert_eq(tr.conveyor.slot_names(), ConveyorState.strings([PROPS, REB, SALV, SONAR, TOW]))


# --- Ballast Balloon ---------------------------------------------------------

func test_ballast_balloon_zeroes_weight_and_oxygen_drain_for_the_dive_but_keeps_the_points():
	var monolith := Treasure.of_dots(5, 22)
	var tr := _holding(Tools.BALLAST_BALLOON)
	tr.set_carried([monolith] as Array[Treasure])
	assert_eq(tr.carried_weight(), 1)
	assert_eq(tr.next_turn_drain(), 2)
	assert_true(_use(tr, Tools.BALLAST_BALLOON, ToolTarget.of_treasure(monolith)))
	assert_eq(tr.carried_weight(), 0)
	assert_eq(tr.next_turn_drain(), 1)
	assert_eq(monolith.points, 22, "still scores in full")
	tr.start_dive()
	assert_false(monolith.o2_free, "the effect ends with the dive")
	assert_false(monolith.weightless)


func test_ballast_balloon_needs_a_carried_treasure():
	var tr := _holding(Tools.BALLAST_BALLOON)
	assert_false(_use(tr, Tools.BALLAST_BALLOON))
	assert_false(_use(tr, Tools.BALLAST_BALLOON, ToolTarget.of_treasure(Treasure.of_dots(1, 3))))
	assert_true(tr.run.hand.has(Tools.BALLAST_BALLOON))


# --- Hydro-Anchor ------------------------------------------------------------

func test_hydro_anchor_flips_a_current_within_four_tiles():
	var tr := _holding(Tools.HYDRO_ANCHOR, ".....>......", 3)
	var tile := tr.trench.tile_at(6)
	assert_true(_use(tr, Tools.HYDRO_ANCHOR, ToolTarget.of_tile(tile)))
	assert_eq(tile.current_dir, Direction.UP)


func test_a_flipped_current_pushes_the_other_way_until_the_next_dive():
	var tr := _holding(Tools.HYDRO_ANCHOR, ".....>......", 6)
	var tile := tr.trench.tile_at(6)
	assert_true(_use(tr, Tools.HYDRO_ANCHOR, ToolTarget.of_tile(tile)))
	tr.resolve_tiles()
	assert_eq(tr.depth, 5, "now an up-current")
	tr.start_dive()
	assert_eq(tile.current_dir, Direction.DOWN, "restored for the next dive")


func test_hydro_anchor_refuses_distant_tiles_and_tiles_without_a_current():
	var tr := _holding(Tools.HYDRO_ANCHOR, ".........>..", 4)
	assert_false(_use(tr, Tools.HYDRO_ANCHOR, ToolTarget.of_tile(tr.trench.tile_at(10))), "6 tiles away")
	assert_false(_use(tr, Tools.HYDRO_ANCHOR, ToolTarget.of_tile(tr.trench.tile_at(3))), "no current")
	assert_false(_use(tr, Tools.HYDRO_ANCHOR))
	assert_eq(tr.trench.tile_at(10).current_dir, Direction.DOWN)


# --- Thermal Siphon ----------------------------------------------------------

func test_thermal_siphon_on_a_vent_gives_four_oxygen():
	var tr := _holding(Tools.THERMAL_SIPHON, "....v.......", 5)
	tr.o2 = 10
	assert_true(_use(tr, Tools.THERMAL_SIPHON))
	assert_eq(tr.o2, 14)


func test_thermal_siphon_works_next_to_a_vent_and_caps_at_max_oxygen():
	var tr := _holding(Tools.THERMAL_SIPHON, "....v.......", 4)
	tr.o2 = 23
	assert_true(_use(tr, Tools.THERMAL_SIPHON))
	assert_eq(tr.o2, 25)


func test_thermal_siphon_needs_a_vent_within_one_tile():
	var tr := _holding(Tools.THERMAL_SIPHON, "....v.......", 2)
	tr.o2 = 10
	assert_false(_use(tr, Tools.THERMAL_SIPHON))
	assert_eq(tr.o2, 10)


func test_thermal_siphon_adds_no_weight_penalty():
	var tr := _holding(Tools.THERMAL_SIPHON, "....v.......", 5)
	assert_true(_use(tr, Tools.THERMAL_SIPHON))
	assert_eq(tr.weight_penalty_next, 0)


# --- Spare O2 Canister -------------------------------------------------------

func test_spare_canister_restores_five_oxygen_capped():
	var tr := _holding(Tools.SPARE_TANK)
	tr.o2 = 12
	assert_true(_use(tr, Tools.SPARE_TANK))
	assert_eq(tr.o2, 17)
	tr.run.hand.add(Tools.SPARE_TANK)
	tr.begin_turn()
	tr.o2 = 23
	assert_true(_use(tr, Tools.SPARE_TANK))
	assert_eq(tr.o2, 25)


func test_spare_canister_clutch_bonus_gives_a_battery_at_six_oxygen_or_less():
	var low := _holding(Tools.SPARE_TANK)
	low.o2 = 6
	assert_true(_use(low, Tools.SPARE_TANK))
	assert_eq(low.conveyor.power_cells, 1)
	var safe := _holding(Tools.SPARE_TANK)
	safe.o2 = 7
	assert_true(_use(safe, Tools.SPARE_TANK))
	assert_eq(safe.conveyor.power_cells, 0)


# --- Magnetic Grapple --------------------------------------------------------

func test_grapple_pulls_any_dot_level_from_a_tile_within_two_tiles():
	var tr := _holding(Tools.MAGNETIC_GRAPPLE, "....5.......", 3)
	var tile := tr.trench.tile_at(5)
	var relic := tile.treasures[0]
	assert_true(_use(tr, Tools.MAGNETIC_GRAPPLE, ToolTarget.of_tile(tile)))
	assert_eq(tr.carried, [relic] as Array[Treasure])
	assert_true(tile.is_empty_sand())


func test_grapple_refuses_far_or_empty_tiles_or_a_full_backpack():
	var tr := _holding(Tools.MAGNETIC_GRAPPLE, ".......5....", 3)
	assert_false(_use(tr, Tools.MAGNETIC_GRAPPLE, ToolTarget.of_tile(tr.trench.tile_at(8))), "five tiles away")
	assert_false(_use(tr, Tools.MAGNETIC_GRAPPLE, ToolTarget.of_tile(tr.trench.tile_at(4))), "nothing there")
	assert_false(_use(tr, Tools.MAGNETIC_GRAPPLE))
	var full := _holding(Tools.MAGNETIC_GRAPPLE, "....5.......", 4)
	full.set_carried(Factory.loot(3))
	assert_false(_use(full, Tools.MAGNETIC_GRAPPLE, ToolTarget.of_tile(full.trench.tile_at(5))))
	assert_true(full.run.hand.has(Tools.MAGNETIC_GRAPPLE))


func test_grapple_leaves_the_ruin_stack_alone():
	var tr := _holding(Tools.MAGNETIC_GRAPPLE, "....", 3)
	var loot: Array[Treasure] = [Treasure.of_dots(1, 2), Treasure.of_dots(1, 2)]
	tr.trench.deposit_lost_loot(loot)
	assert_false(_use(tr, Tools.MAGNETIC_GRAPPLE, ToolTarget.of_tile(tr.trench.tile_at(4))))


func test_grapple_pickup_keeps_weight_without_modules():
	var tr := _holding(Tools.MAGNETIC_GRAPPLE, "....5.......", 5)
	assert_true(_use(tr, Tools.MAGNETIC_GRAPPLE, ToolTarget.of_tile(tr.trench.tile_at(5))))
	assert_false(tr.carried[0].weightless)


# --- Emergency Overclock -----------------------------------------------------

func test_overclock_trades_two_oxygen_for_two_batteries():
	var tr := _holding(Tools.EMERGENCY_OVERCLOCK)
	tr.o2 = 10
	assert_true(_use(tr, Tools.EMERGENCY_OVERCLOCK))
	assert_eq([tr.o2, tr.conveyor.power_cells], [8, 2])


func test_overclock_needs_at_least_three_oxygen_so_one_remains():
	var tr := _holding(Tools.EMERGENCY_OVERCLOCK)
	tr.o2 = 2
	assert_false(_use(tr, Tools.EMERGENCY_OVERCLOCK))
	assert_eq([tr.o2, tr.conveyor.power_cells], [2, 0])
	tr.o2 = 3
	assert_true(_use(tr, Tools.EMERGENCY_OVERCLOCK))
	assert_eq(tr.o2, 1)


func test_overclock_batteries_respect_the_cap_of_three():
	var tr := _holding(Tools.EMERGENCY_OVERCLOCK)
	tr.conveyor.power_cells = 2
	assert_true(_use(tr, Tools.EMERGENCY_OVERCLOCK))
	assert_eq(tr.conveyor.power_cells, 3)


func test_req_tool_004_tools_never_change_turn_rules():
	var tr := _holding(Tools.LIFT_BAG)
	var ap_before := tr.run.archive_points
	var drain_before := tr.next_turn_drain()
	assert_true(_use(tr, Tools.LIFT_BAG))
	assert_eq(tr.run.archive_points, ap_before, "tools never give AP")
	assert_eq(tr.next_turn_drain(), drain_before, "tools never change the drain")
	assert_true(tr.tool_used_this_turn)


func test_req_tool_016_lift_bag_adds_one_slot():
	var tr := _holding(Tools.LIFT_BAG, "....", 1)
	tr.set_carried(Factory.loot(3))
	assert_false(tr.backpack_has_room())
	assert_true(_use(tr, Tools.LIFT_BAG))
	assert_true(tr.backpack_has_room())
	assert_eq(tr.backpack_capacity(), 4)
	tr.start_dive()
	assert_eq(tr.backpack_capacity(), 3, "bonus lasts this dive only")


func test_req_tool_018_charge_pick_clears_coral_and_snag():
	var coral := _holding(Tools.CHARGE_PICK, ".c..", 1)
	assert_true(_use(coral, Tools.CHARGE_PICK, ToolTarget.of_tile(coral.trench.tile_at(2))))
	assert_false(coral.trench.tile_at(2).has_coral)
	assert_true(coral.trench.tile_at(2).is_empty_sand())
	var snag := _holding(Tools.CHARGE_PICK, "....", 1)
	snag.trench.tiles[1] = TrenchTile.cable_snag()
	# mutate segment too for depth_of
	snag.trench.tile_at(2).has_cable_snag = true
	snag.trench.tile_at(2).empty_sand = false
	assert_true(_use(snag, Tools.CHARGE_PICK, ToolTarget.of_tile(snag.trench.tile_at(2))))
	assert_false(snag.trench.tile_at(2).has_cable_snag)


func test_req_tool_012_ping_reveals_tier_and_identity_only():
	var tr := _holding(Tools.PING, "1.2.3....", 0)
	tr.trench.tile_at(1).has_silt_cloud = true
	assert_true(_use(tr, Tools.PING))
	assert_true(tr.trench.tile_at(1).revealed, "silt does not block Ping")
	assert_true(tr.trench.tile_at(1).treasures[0].known_identity)
	assert_false(tr.trench.tile_at(1).treasures[0].known, "points stay hidden")
	assert_false(tr.trench.tile_at(3).revealed, "only the nearest")


func test_req_tool_013_loaded_dice_rerolls_and_reveals():
	var tr := _holding(Tools.LOADED_DICE, "....4....", 3)
	tr.run.rng.seed = 42
	var tile := tr.trench.tile_at(5)
	var before_id := tile.treasures[0].relic_id
	assert_true(_use(tr, Tools.LOADED_DICE, ToolTarget.of_tile(tile)))
	assert_true(tile.revealed)
	assert_true(tile.treasures[0].known_identity)
	assert_false(tile.treasures[0].known)
	assert_false(tile.treasures[0].relic_id.is_empty())
	## Far tile is refused.
	var far := _holding(Tools.LOADED_DICE, "........4", 1)
	assert_false(_use(far, Tools.LOADED_DICE, ToolTarget.of_tile(far.trench.tile_at(9))))
