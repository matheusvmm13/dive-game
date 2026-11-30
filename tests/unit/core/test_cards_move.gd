extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _dive(spec: String, depth: int, level: int = 1, card: String = "") -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	if card != "" and level > 1:
		tr.run.card_levels[card] = level
	tr.start_dive()
	tr.depth = depth
	return tr


# --- Propellers ------------------------------------------------------------------

func test_level_one_propellers_move_strength_minus_treasures_carried():
	var tr := _dive("..........", 0)
	tr.set_carried(Factory.loot(2))
	assert_eq(PropellersCard.budget(tr, 5), 3)
	assert_eq(PropellersCard.budget(tr, 3), 1)


func test_level_one_propellers_always_move_at_least_one():
	var tr := _dive("..........", 0)
	tr.set_carried(Factory.loot(3))
	assert_eq(PropellersCard.budget(tr, 2), 1)
	assert_eq(PropellersCard.budget(tr, 1), 1)


func test_level_two_propellers_ignore_weight_entirely():
	var tr := _dive("..........", 0, 2, ConveyorState.ID_PROPELLERS)
	tr.set_carried(Factory.loot(3))
	tr.weight_penalty = 2
	assert_eq(PropellersCard.budget(tr, 4), 4)


func test_the_vent_penalty_weighs_on_level_one_propellers_for_a_turn():
	var tr := _dive("..........", 0)
	tr.weight_penalty = 1
	assert_eq(PropellersCard.budget(tr, 3), 2)


func test_titanium_fins_lighten_level_one_propellers_by_one():
	var tr := _dive("..........", 0)
	tr.run.modules.append(SuitModules.TITANIUM_FINS)
	tr.set_carried(Factory.loot(2))
	assert_eq(PropellersCard.budget(tr, 5), 4)


func test_ballasted_treasure_is_weightless_for_propellers():
	var tr := _dive("..........", 0)
	var loot := Factory.loot(2)
	loot[0].weightless = true
	tr.set_carried(loot)
	assert_eq(PropellersCard.budget(tr, 5), 4)


func test_propellers_move_down_or_up_by_the_chosen_amount():
	var tr := _dive("..........", 4)
	assert_eq(PropellersCard.check(tr, 3, Direction.DOWN, 3), "")
	PropellersCard.play(tr, 3, Direction.DOWN, 3)
	assert_eq(tr.depth, 7)
	PropellersCard.play(tr, 3, Direction.UP, 2)
	assert_eq(tr.depth, 5)


func test_propellers_may_move_zero_tiles():
	var tr := _dive("..........", 4)
	assert_eq(PropellersCard.check(tr, 2, Direction.DOWN, 0), "")
	PropellersCard.play(tr, 2, Direction.DOWN, 0)
	assert_eq(tr.depth, 4)


func test_propellers_cannot_exceed_their_budget_or_use_a_bad_direction():
	var tr := _dive("..........", 4)
	assert_ne(PropellersCard.check(tr, 2, Direction.DOWN, 3), "")
	assert_ne(PropellersCard.check(tr, 2, Direction.DOWN, -1), "")
	assert_ne(PropellersCard.check(tr, 2, 0, 1), "")


func test_propellers_pay_the_extra_movement_to_smash_coral():
	var tr := _dive("...c......", 2)
	PropellersCard.play(tr, 3, Direction.DOWN, 3)
	assert_eq(tr.depth, 4, "1 step, 1 smash, 1 step in")


# --- Tow Cable -------------------------------------------------------------------

func test_level_one_tow_pulls_up_to_strength_tiles_for_one_oxygen_each():
	var tr := _dive("..........", 8)
	tr.set_carried(Factory.loot(3))
	assert_eq(TowCableCard.max_pull(tr, 3), 3, "weight is ignored")
	assert_eq(TowCableCard.check(tr, 3, 3), "")
	TowCableCard.play(tr, 3, 3)
	assert_eq([tr.depth, tr.o2], [5, 22])


func test_level_two_tow_pulls_two_extra_tiles_for_one_oxygen_per_two_tiles():
	var tr := _dive("..........", 9, 2, ConveyorState.ID_TOW)
	assert_eq(TowCableCard.max_pull(tr, 2), 4)
	TowCableCard.play(tr, 2, 4)
	assert_eq([tr.depth, tr.o2], [5, 23])


func test_level_two_tow_rounds_an_odd_pull_up():
	var tr := _dive("..........", 9, 2, ConveyorState.ID_TOW)
	TowCableCard.play(tr, 2, 3)
	assert_eq(tr.o2, 23)
	assert_eq(TowCableCard.oxygen_cost(2, 3), 2)
	assert_eq(TowCableCard.oxygen_cost(1, 3), 3)


func test_tow_cannot_pull_beyond_its_range_or_downward():
	var tr := _dive("..........", 8)
	assert_ne(TowCableCard.check(tr, 2, 3), "")
	assert_ne(TowCableCard.check(tr, 2, -1), "")


func test_tow_may_not_spend_the_last_oxygen():
	var tr := _dive("..........", 8)
	tr.o2 = 3
	assert_ne(TowCableCard.check(tr, 3, 3), "", "would leave 0")
	assert_eq(TowCableCard.check(tr, 3, 2), "")


func test_tow_to_the_submarine_surfaces_when_oxygen_remains():
	var tr := _dive("..........", 2)
	tr.o2 = 5
	TowCableCard.play(tr, 3, 2)
	assert_true(tr.extracted)
	assert_eq(tr.o2, 3)


func test_tow_pays_the_extra_pull_to_smash_coral_but_oxygen_per_tile_moved():
	var tr := _dive("..c.......", 5)
	TowCableCard.play(tr, 4, 4)
	assert_eq(tr.depth, 2, "3 tiles moved (4, 3 after a smash costing 1 pull)")
	assert_eq(tr.o2, 22)


func test_tow_ignores_weight_and_penalties():
	var tr := _dive("..........", 8)
	tr.set_carried(Factory.loot(3))
	tr.weight_penalty = 2
	assert_eq(TowCableCard.max_pull(tr, 1), 1)


# --- Rebreather ------------------------------------------------------------------

func test_rebreather_restores_strength_oxygen_up_to_the_maximum():
	var tr := _dive("....", 1)
	tr.o2 = 10
	RebreatherCard.play(tr, 4)
	assert_eq(tr.o2, 14)
	RebreatherCard.play(tr, 20)
	assert_eq(tr.o2, 25)


func test_level_one_rebreather_does_not_waive_treasure_drain():
	var tr := _dive("....", 1)
	RebreatherCard.play(tr, 2)
	assert_false(tr.ignore_drain_next)


func test_level_two_rebreather_also_waives_treasure_drain_for_the_next_turn():
	var tr := _dive("....", 1, 2, ConveyorState.ID_REBREATHER)
	tr.o2 = 10
	tr.set_carried(Factory.loot(2))
	RebreatherCard.play(tr, 2)
	assert_eq(tr.o2, 12)
	assert_true(tr.ignore_drain_next)
