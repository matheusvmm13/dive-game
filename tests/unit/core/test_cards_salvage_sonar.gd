extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

var _revealed: Array = []
var _draws: Array = []


func _dive(spec: String, depth: int, level: int = 1, card: String = "") -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	if card != "" and level > 1:
		tr.run.card_levels[card] = level
	tr.start_dive()
	tr.depth = depth
	_revealed = []
	_draws = []
	tr.tiles_revealed.connect(func(tiles: Array[TrenchTile]) -> void: _revealed.append(tiles.size()))
	tr.tools_drawn.connect(func(draw: int, keep: int) -> void: _draws.append([draw, keep]))
	return tr


func _fingerprint(tr: TurnResolver) -> Array:
	return [tr.depth, tr.o2, tr.conveyor.slot_names(), tr.conveyor.power_cells, tr.carried.size(),
		tr.extracted, tr.blacked_out, tr.trench.tile_at(tr.depth).revealed if tr.current_tile() else false]


# --- Salvage: picking up ---------------------------------------------------------

func test_salvage_picks_up_treasure_up_to_the_strength_in_dots():
	var tr := _dive("..3..", 3)
	tr.trench.tile_at(3).revealed = true
	assert_ne(SalvageCard.pickup_check(tr, 2), "", "a revealed 3-dot treasure needs strength 3")
	assert_eq(SalvageCard.pickup_check(tr, 3), "")
	SalvageCard.play_pickup(tr, 3)
	assert_eq(tr.carried.size(), 1)
	assert_eq(tr.carried[0].dots, 3)
	assert_true(tr.trench.tile_at(3).is_empty_sand(), "the tile becomes Empty Sand")


func test_level_two_salvage_reaches_two_dots_higher():
	var tr := _dive("..5..", 3, 2, ConveyorState.ID_SALVAGE)
	tr.trench.tile_at(3).revealed = true
	assert_ne(SalvageCard.pickup_check(tr, 2), "")
	assert_eq(SalvageCard.pickup_check(tr, 3), "")


func test_salvage_needs_a_treasure_on_the_current_tile():
	var tr := _dive("..1..", 2)
	assert_ne(SalvageCard.pickup_check(tr, 5), "")
	var at_sub := _dive("1", 0)
	assert_ne(SalvageCard.pickup_check(at_sub, 5), "")


func test_the_backpack_holds_three_slots():
	var tr := _dive("1", 1)
	tr.set_carried(Factory.loot(3))
	assert_ne(SalvageCard.pickup_check(tr, 5), "")


func test_a_level_two_pickup_of_a_four_or_five_dot_treasure_draws_a_gadget():
	var tr := _dive("4", 1, 2, ConveyorState.ID_SALVAGE)
	SalvageCard.play_pickup(tr, 2)
	assert_eq(_draws, [[1, 1]])


func test_lower_dots_or_level_one_draw_no_gadget():
	var low := _dive("3", 1, 2, ConveyorState.ID_SALVAGE)
	SalvageCard.play_pickup(low, 2)
	var l1 := _dive("4", 1)
	SalvageCard.play_pickup(l1, 4)
	assert_eq(_draws, [])


func test_the_salvage_magnet_makes_only_the_first_pickup_weightless():
	var tr := _dive("12", 1)
	tr.run.modules.append(SuitModules.SALVAGE_MAGNET)
	SalvageCard.play_pickup(tr, 1)
	tr.depth = 2
	SalvageCard.play_pickup(tr, 2)
	assert_true(tr.carried[0].weightless)
	assert_false(tr.carried[1].weightless)


# --- Salvage: the Abyssal Ruin Stack ---------------------------------------------

func _stack_dive(strength_level: int = 1) -> TurnResolver:
	var tr := _dive("..", 2, strength_level, ConveyorState.ID_SALVAGE)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13), Treasure.of_dots(1, 2)]
	tr.trench.deposit_lost_loot(loot)
	return tr


func test_a_ruin_stack_needs_strength_for_its_highest_dot():
	var tr := _stack_dive()
	assert_ne(SalvageCard.pickup_check(tr, 3), "")
	assert_eq(SalvageCard.pickup_check(tr, 4), "")


func test_a_ruin_stack_takes_one_slot_and_comes_up_whole():
	var tr := _stack_dive()
	tr.set_carried(Factory.loot(2))
	assert_eq(SalvageCard.pickup_check(tr, 4), "", "two slots used, one free")
	SalvageCard.play_pickup(tr, 4)
	assert_eq(tr.carried.size(), 5)
	assert_eq(tr.backpack_slots_used(), 3)
	assert_true(tr.trench.tile_at(2).is_empty_sand())
	assert_eq(tr.carried_points(), 5 + 13 + 2 + 2 * 2, "the stack keeps its points")


func test_a_full_backpack_cannot_take_a_ruin_stack():
	var tr := _stack_dive()
	tr.set_carried(Factory.loot(3))
	assert_ne(SalvageCard.pickup_check(tr, 4), "")


# --- Salvage: dropping for oxygen --------------------------------------------------

func test_dropping_a_treasure_on_empty_sand_restores_strength_oxygen():
	var tr := _dive("....", 2)
	tr.o2 = 10
	tr.set_carried(Factory.loot(2))
	var dropped := tr.carried[1]
	assert_eq(SalvageCard.drop_check(tr, 1), "")
	SalvageCard.play_drop(tr, 3, 1)
	assert_eq([tr.o2, tr.carried.size()], [13, 1])
	var tile := tr.trench.tile_at(2)
	assert_eq(tile.treasures, [dropped] as Array[Treasure])
	assert_true(tile.revealed, "it lies face-up")


func test_level_two_drop_restores_two_extra_oxygen():
	var tr := _dive("....", 2, 2, ConveyorState.ID_SALVAGE)
	tr.o2 = 10
	tr.set_carried(Factory.loot(1))
	SalvageCard.play_drop(tr, 3, 0)
	assert_eq(tr.o2, 15)


func test_drop_oxygen_is_capped_at_the_maximum():
	var tr := _dive("....", 2)
	tr.o2 = 24
	tr.set_carried(Factory.loot(1))
	SalvageCard.play_drop(tr, 5, 0)
	assert_eq(tr.o2, 25)


func test_a_treasure_can_only_be_dropped_on_empty_sand():
	var on_treasure := _dive("1...", 1)
	on_treasure.set_carried(Factory.loot(1))
	assert_ne(SalvageCard.drop_check(on_treasure, 0), "")
	var on_vent := _dive("v...", 1)
	on_vent.set_carried(Factory.loot(1))
	assert_ne(SalvageCard.drop_check(on_vent, 0), "")
	var at_sub := _dive("....", 0)
	at_sub.set_carried(Factory.loot(1))
	assert_ne(SalvageCard.drop_check(at_sub, 0), "")


func test_dropping_needs_a_carried_treasure_at_that_index():
	var tr := _dive("....", 2)
	assert_ne(SalvageCard.drop_check(tr, 0), "")
	tr.set_carried(Factory.loot(1))
	assert_ne(SalvageCard.drop_check(tr, 1), "")


func test_a_dropped_treasure_can_be_picked_up_again():
	var tr := _dive("....", 2)
	tr.set_carried(Factory.loot(1, 3))
	SalvageCard.play_drop(tr, 1, 0)
	assert_eq(SalvageCard.pickup_check(tr, 3), "")
	assert_ne(SalvageCard.pickup_check(tr, 2), "")


func test_dropping_a_stacked_treasure_leaves_the_rest_of_the_stack_in_one_slot():
	var tr := _dive("....", 2)
	var carried := Factory.loot(3)
	carried[0].stacked = true
	carried[1].stacked = true
	var dropped := carried[0]
	tr.set_carried(carried)
	SalvageCard.play_drop(tr, 1, 0)
	assert_false(dropped.stacked)
	assert_eq(tr.backpack_slots_used(), 2)


# --- Sonar -----------------------------------------------------------------------

func test_sonar_reveals_the_nearest_unrevealed_mystery_tiles_below():
	var tr := _dive("..1.2.3.4", 2)
	SonarCard.play(tr, 2)
	assert_true(tr.trench.tile_at(3).revealed)
	assert_true(tr.trench.tile_at(5).revealed)
	assert_false(tr.trench.tile_at(7).revealed)
	assert_eq(_revealed, [2])


func test_sonar_never_looks_behind_and_skips_what_it_already_showed():
	var tr := _dive("1.2.3.4", 3)
	tr.trench.tile_at(5).revealed = true
	assert_eq(SonarCard.targets(tr, 1).size(), 1)
	assert_eq(SonarCard.targets(tr, 1)[0].depth, 7)
	assert_false(tr.trench.tile_at(1).revealed)


func test_sonar_works_from_the_submarine():
	var tr := _dive("1.2", 0)
	SonarCard.play(tr, 5)
	assert_true(tr.trench.tile_at(1).revealed)
	assert_true(tr.trench.tile_at(3).revealed)


func test_level_two_sonar_reveals_two_more_tiles():
	var tr := _dive("1111111", 0, 2, ConveyorState.ID_SONAR)
	SonarCard.play(tr, 2)
	assert_eq(_revealed, [4])


func test_level_two_sonar_awards_a_battery_for_a_four_or_five_dot_reveal():
	var tr := _dive("14", 0, 2, ConveyorState.ID_SONAR)
	SonarCard.play(tr, 1)
	assert_eq(tr.conveyor.power_cells, 1)
	var five := _dive("15", 0, 2, ConveyorState.ID_SONAR)
	SonarCard.play(five, 1)
	assert_eq(five.conveyor.power_cells, 1)


func test_level_two_sonar_without_a_high_dot_gives_no_battery():
	var tr := _dive("13", 0, 2, ConveyorState.ID_SONAR)
	SonarCard.play(tr, 1)
	assert_eq(tr.conveyor.power_cells, 0)


func test_level_one_sonar_never_awards_batteries():
	var tr := _dive("55", 0)
	SonarCard.play(tr, 2)
	assert_eq(tr.conveyor.power_cells, 0)


func test_sonar_with_nothing_to_reveal_is_legal_and_silent():
	var tr := _dive("....", 0)
	SonarCard.play(tr, 3)
	assert_eq(_revealed, [])
	assert_eq(SonarCard.targets(tr, 3).size(), 0)


func test_req_card_003_salvage_takes_relic_within_strength():
	var tr := _dive("..2...", 3)
	tr.trench.tile_at(3).revealed = true
	assert_eq(SalvageCard.pickup_check(tr, 2), "")
	SalvageCard.play_pickup(tr, 2)
	assert_eq(tr.carried.size(), 1)
	assert_true(tr.trench.tile_at(3).is_empty_sand())
	assert_true(tr.carried[0].known_identity)


func test_req_card_004_failed_salvage_reveals_tier_spends_turn():
	var tr := _dive("..4...", 3)
	assert_false(tr.trench.tile_at(3).revealed)
	assert_eq(SalvageCard.pickup_check(tr, 2), "")
	var before := tr.conveyor.slot_names()
	var report := TurnMachine.execute(tr, TurnAction.salvage(3, 0, true))
	assert_true(report.legal, report.reason)
	assert_true(tr.trench.tile_at(3).revealed, "tier shows")
	assert_true(tr.trench.tile_at(3).is_mystery(), "relic stays")
	assert_eq(tr.carried.size(), 0)
	assert_false(tr.trench.tile_at(3).treasures[0].known, "points stay hidden")
	assert_false(tr.trench.tile_at(3).treasures[0].known_identity)
	assert_ne(tr.conveyor.slot_names(), before, "belt shifted: the turn was spent")


func test_req_card_005_salvage_refusal_cases_spend_no_turn():
	var heavy := _dive("..4...", 3)
	heavy.trench.tile_at(3).revealed = true
	var before := _fingerprint(heavy)
	var report := TurnMachine.execute(heavy, TurnAction.salvage(3, 0, true))
	assert_false(report.legal)
	assert_true(report.detail.contains("cannot lift") or report.reason == TurnReport.REASON_CARD)
	assert_eq(_fingerprint(heavy), before)
	var full := _dive("..2...", 3)
	full.set_carried(Factory.loot(3))
	before = _fingerprint(full)
	report = TurnMachine.execute(full, TurnAction.salvage(3, 0, true))
	assert_false(report.legal)
	assert_eq(report.detail, "Backpack is full")
	assert_false(full.trench.tile_at(3).revealed, "hidden stays hidden when refused for a full pack")
	assert_eq(_fingerprint(full), before)


func test_req_card_010_sonar_reveals_tier_identity_and_points():
	var tr := _dive("1.2.3....", 0)
	SonarCard.play(tr, 2)
	assert_true(tr.trench.tile_at(1).revealed)
	assert_true(tr.trench.tile_at(3).revealed)
	assert_false(tr.trench.tile_at(5).revealed)
	assert_true(tr.trench.tile_at(1).treasures[0].known)
	assert_true(tr.trench.tile_at(1).treasures[0].known_identity)
	assert_true(tr.trench.tile_at(3).treasures[0].known)
