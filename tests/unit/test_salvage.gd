extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const SALVAGE := ConveyorState.ID_SALVAGE


## One-row-per-depth trench where `depth` holds `loot` (null = plain sand tile).
func _resolver_on_loot(loot: Treasure, depth: int = 5) -> TurnResolver:
	var g := TrenchGraph.new()
	for d in range(1, 11):
		g.add_row(TrenchTile.with_treasure(loot) if d == depth and loot != null else TrenchTile.plain())
	return Factory.resolver_on(g, depth)


func test_salvage_max_tier_l1_is_strength_capped_at_four():
	var expected := {1: 1, 2: 2, 3: 3, 4: 4, 5: 4, 6: 4, 7: 4}
	for s in expected:
		assert_eq(ActionCards.salvage_max_tier(s), expected[s], "S=%d" % s)


func test_grab_takes_the_treasure_on_the_current_tile():
	var loot := Treasure.of_tier(3, 13)
	var tr := _resolver_on_loot(loot)
	# Salvage starts in slot 3 -> S=3 -> may grab up to tier 3.
	assert_true(tr.play_salvage(3, 0, true))
	assert_eq(tr.carried, [loot] as Array[Treasure])
	var tile := tr.trench.tile_at(5, tr.lane_choices)
	assert_true(tile.treasures.is_empty())
	assert_true(tile.empty_sand, "emptied tile becomes Empty Sand")
	assert_eq(tr.conveyor.slots[0], SALVAGE)


func test_grab_above_the_tier_limit_is_illegal_and_changes_nothing():
	var loot := Treasure.of_tier(4, 20)
	var tr := _resolver_on_loot(loot)
	assert_false(tr.play_salvage(3, 0, true), "S=3 cannot lift a tier 4")
	assert_true(tr.carried.is_empty())
	assert_eq(tr.trench.tile_at(5, tr.lane_choices).treasures, [loot] as Array[Treasure])
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_a_battery_raises_strength_enough_for_a_tier_four():
	var tr := _resolver_on_loot(Treasure.of_tier(4, 20))
	tr.conveyor.batteries = 1
	assert_true(tr.play_salvage(3, 1, true))
	assert_eq(tr.carried.size(), 1)
	assert_eq(tr.conveyor.batteries, 0)


func test_grab_needs_a_treasure_and_a_tile():
	var tr := _resolver_on_loot(null)
	assert_false(tr.play_salvage(3, 0, true), "empty tile")
	var at_sub := _resolver_on_loot(Treasure.of_tier(1, 3))
	at_sub.depth = 0
	assert_false(at_sub.play_salvage(3, 0, true), "the submarine has no tile")


func test_salvage_must_be_the_card_in_the_slot():
	var tr := _resolver_on_loot(Treasure.of_tier(1, 3))
	assert_false(tr.play_salvage(2, 0, true), "slot 2 holds Rebreather")


func test_drop_puts_carried_treasures_on_an_empty_tile_and_lightens_the_load():
	var tr := _resolver_on_loot(null)
	var haul := Factory.weighted(3)
	tr.set_carried(haul)
	assert_eq(tr.total_weight(), 3)
	assert_true(tr.play_salvage(3, 0, false, [haul[0], haul[1]] as Array[Treasure]))
	assert_eq(tr.carried, [haul[2]] as Array[Treasure])
	assert_eq(tr.total_weight(), 1)
	assert_eq(tr.turn_o2_drain(), 2, "dropped loot stops draining oxygen")
	assert_eq(tr.trench.tile_at(5, tr.lane_choices).treasures.size(), 2)


func test_drop_is_limited_to_strength_treasures():
	var tr := _resolver_on_loot(null)
	var haul := Factory.weighted(5)
	tr.set_carried(haul)
	assert_false(tr.play_salvage(3, 0, false, haul.slice(0, 4) as Array[Treasure]), "S=3 drops at most 3")
	assert_eq(tr.carried.size(), 5)


func test_drop_onto_a_tile_that_still_holds_treasure_is_illegal():
	var tr := _resolver_on_loot(Treasure.of_tier(1, 3))
	var haul := Factory.weighted(1)
	tr.set_carried(haul)
	assert_false(tr.play_salvage(3, 0, false, haul))
	assert_eq(tr.carried.size(), 1)


func test_drop_only_accepts_treasures_actually_carried():
	var tr := _resolver_on_loot(null)
	var stranger: Array[Treasure] = [Treasure.of_tier(1, 3)]
	assert_false(tr.play_salvage(3, 0, false, stranger))


func test_salvage_with_no_grab_and_nothing_to_drop_is_illegal():
	var tr := _resolver_on_loot(null)
	assert_false(tr.play_salvage(3, 0, false))


func test_dropped_loot_lies_face_up_and_is_not_a_hidden_mystery_tile():
	var tr := _resolver_on_loot(null)
	var haul := Factory.weighted(1)
	tr.set_carried(haul)
	assert_true(tr.play_salvage(3, 0, false, haul))
	var tile := tr.trench.tile_at(5, tr.lane_choices)
	assert_true(tile.revealed)
	assert_false(tile.is_unrevealed_mystery())
