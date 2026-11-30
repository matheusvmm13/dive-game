extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const SALVAGE := ConveyorState.ID_SALVAGE


func _loot(tier: int = 2, points: int = 8) -> Treasure:
	return Treasure.of_tier(tier, points)


func _salvage_in_slot(tr: TurnResolver, slot: int) -> void:
	var others: Array[String] = []
	for id in ConveyorState.DEFAULT_ORDER:
		if id != SALVAGE:
			others.append(id)
	others.insert(slot - 1, SALVAGE)
	tr.conveyor.slots = others


## 10 plain rows, with `loot` on the given depths.
func _trench(loot_by_depth: Dictionary) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, 11):
		g.add_row(TrenchTile.with_treasure(loot_by_depth[d]) if loot_by_depth.has(d) else TrenchTile.plain())
	return g


func _level_two(tr: TurnResolver) -> TurnResolver:
	tr.run.card_levels[SALVAGE] = 2
	return tr


# --- card math -------------------------------------------------------------

func test_reach_claw_needs_level_two_and_strength_three():
	assert_true(ActionCards.salvage_reach_available(3, 2))
	assert_false(ActionCards.salvage_reach_available(2, 2))
	assert_false(ActionCards.salvage_reach_available(7, 1))


func test_second_grab_is_level_one_at_exactly_five_and_level_two_from_five():
	assert_true(ActionCards.salvage_second_grab_available(5, 1))
	assert_false(ActionCards.salvage_second_grab_available(4, 1))
	assert_false(ActionCards.salvage_second_grab_available(6, 1))
	assert_false(ActionCards.salvage_second_grab_available(4, 2))
	for s in [5, 6, 7]:
		assert_true(ActionCards.salvage_second_grab_available(s, 2))


func test_battery_bonus_follows_the_gdd_table():
	assert_eq(ActionCards.salvage_battery_bonus(4, 1, false), 0)
	assert_eq(ActionCards.salvage_battery_bonus(5, 1, false), 1, "L1 S5 takes the battery...")
	assert_eq(ActionCards.salvage_battery_bonus(5, 1, true), 0, "...or the second item")
	assert_eq(ActionCards.salvage_battery_bonus(6, 1, false), 1)
	assert_eq(ActionCards.salvage_battery_bonus(4, 2, false), 0)
	for s in [5, 6, 7]:
		assert_eq(ActionCards.salvage_battery_bonus(s, 2, true), 1)
		assert_eq(ActionCards.salvage_battery_bonus(s, 2, false), 1)


func test_only_strength_six_and_seven_ignore_the_new_loots_drain():
	assert_false(ActionCards.salvage_ignores_drain(5))
	assert_true(ActionCards.salvage_ignores_drain(6))
	assert_true(ActionCards.salvage_ignores_drain(7))


# --- adjacency -------------------------------------------------------------

func test_adjacent_tiles_are_the_rows_above_and_below():
	var g := Factory.straight(5)
	var adjacent := g.adjacent_tiles(3, [])
	assert_eq(adjacent.size(), 2)
	assert_true(adjacent.has(g.tile_at(2, [])))
	assert_true(adjacent.has(g.tile_at(4, [])))


func test_adjacent_tiles_at_the_ends_have_one_neighbour():
	var g := Factory.straight(5)
	assert_eq(g.adjacent_tiles(1, []), [g.tile_at(2, [])] as Array[TrenchTile])
	assert_eq(g.adjacent_tiles(5, []), [g.tile_at(4, [])] as Array[TrenchTile])
	assert_eq(g.adjacent_tiles(0, []), [g.tile_at(1, [])] as Array[TrenchTile], "the submarine touches row 1")


func test_a_fork_lane_tile_is_also_adjacent_to_its_parallel_tile():
	var left := Factory.tiles(2)
	var right := Factory.tiles(2)
	var g := Factory.with_fork(1, left, right, 1)
	var adjacent := g.adjacent_tiles(2, [ForkBlock.LEFT]) # on left[0]
	assert_true(adjacent.has(right[0]))
	assert_true(adjacent.has(left[1]))
	assert_false(adjacent.has(right[1]), "only the parallel tile, not the other lane's neighbours")


# --- Reach Claw ------------------------------------------------------------

func test_reach_claw_grabs_from_an_adjacent_row_without_moving():
	var prize := _loot()
	var tr := _level_two(Factory.resolver_on(_trench({6: prize}), 5))
	var tile := tr.trench.tile_at(6, tr.lane_choices)
	assert_true(tr.play_salvage(3, 0, true, [] as Array[Treasure], tile)) # S=3
	assert_eq(tr.depth, 5)
	assert_eq(tr.carried, [prize] as Array[Treasure])
	assert_true(tile.empty_sand)


func test_reach_claw_crosses_to_the_parallel_fork_tile():
	var prize := _loot(3, 13)
	var right: Array[TrenchTile] = [TrenchTile.with_treasure(prize), TrenchTile.plain()]
	var g := Factory.with_fork(2, Factory.tiles(2), right, 1)
	var tr := _level_two(Factory.resolver_on(g, 3)) # left lane, first fork row
	assert_true(tr.play_salvage(3, 0, true, [] as Array[Treasure], right[0]))
	assert_eq(tr.carried, [prize] as Array[Treasure])


func test_reach_claw_is_refused_at_level_one_low_strength_and_for_distant_tiles():
	var tile_loot := {6: _loot(), 7: _loot()}
	var one := Factory.resolver_on(_trench(tile_loot), 5)
	assert_false(one.play_salvage(3, 0, true, [] as Array[Treasure], one.trench.tile_at(6, [])), "level I")
	var low := _level_two(Factory.resolver_on(_trench(tile_loot), 5))
	_salvage_in_slot(low, 2) # S=2
	assert_false(low.play_salvage(2, 0, true, [] as Array[Treasure], low.trench.tile_at(6, [])), "S < 3")
	var far := _level_two(Factory.resolver_on(_trench(tile_loot), 5))
	assert_false(far.play_salvage(3, 0, true, [] as Array[Treasure], far.trench.tile_at(7, [])), "two rows away")
	assert_true(far.carried.is_empty())
	assert_eq(far.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_reach_claw_can_lift_a_tier_four_from_the_next_row():
	var tr := _level_two(Factory.resolver_on(_trench({6: _loot(4, 20)}), 5))
	assert_true(tr.play_salvage(3, 0, true, [] as Array[Treasure], tr.trench.tile_at(6, [])), "L2 S=3 lifts tier 4")
	assert_eq(tr.carried[0].tier, 4)


func test_hot_swap_through_the_claw_exchanges_on_the_adjacent_tile():
	var mine := _loot(1, 3)
	var prize := _loot(3, 13)
	var tr := _level_two(Factory.resolver_on(_trench({6: prize}), 5))
	tr.set_carried([mine] as Array[Treasure])
	var tile := tr.trench.tile_at(6, [])
	assert_true(tr.play_salvage(3, 0, true, [mine] as Array[Treasure], tile))
	assert_eq(tr.carried, [prize] as Array[Treasure])
	assert_eq(tile.treasures, [mine] as Array[Treasure])


func test_a_claw_source_without_a_grab_is_illegal():
	var tr := _level_two(Factory.resolver_on(_trench({6: _loot()}), 5))
	var haul := Factory.weighted(1)
	tr.set_carried(haul)
	assert_false(tr.play_salvage(3, 0, false, haul, tr.trench.tile_at(6, [])))


# --- strength 5+ bonuses ---------------------------------------------------

func _stack_run(level: int, points: Array) -> TurnResolver:
	var g := Factory.straight(2)
	var loot: Array[Treasure] = []
	for p in points:
		loot.append(Treasure.of_tier(3, p))
	g.deposit_ruin_stack(loot)
	var tr := Factory.resolver_on(g, 3) # standing on the stack
	if level == 2:
		tr.run.card_levels[SALVAGE] = 2
	_salvage_in_slot(tr, 5)
	return tr


func test_level_one_strength_five_grab_earns_a_battery_by_default():
	var tr := Factory.resolver_on(_trench({5: _loot()}), 5)
	_salvage_in_slot(tr, 5)
	assert_true(tr.play_salvage(5, 0, true))
	assert_eq(tr.conveyor.batteries, 1)


func test_level_one_strength_five_can_take_a_second_item_from_the_stack_instead():
	var tr := _stack_run(1, [16, 13, 11])
	var stack := tr.current_tile()
	assert_true(tr.play_salvage(5, 0, true, [] as Array[Treasure], null, stack))
	assert_eq(tr.carried.map(func(t): return t.points), [16, 13])
	assert_eq(tr.conveyor.batteries, 0, "second item or battery, not both")
	assert_eq(stack.treasures.size(), 1)


func test_level_one_second_item_must_come_from_the_ruin_stack_underfoot():
	var pile := TrenchTile.with_treasure(_loot(2, 8))
	pile.put(_loot(2, 7))
	var g := TrenchGraph.new()
	g.add_row(pile)
	g.add_row(TrenchTile.with_treasure(_loot()))
	var tr := Factory.resolver_on(g, 1)
	_salvage_in_slot(tr, 5)
	assert_false(tr.play_salvage(5, 0, true, [] as Array[Treasure], null, pile), "a loose pile is not a stack")
	assert_false(tr.play_salvage(5, 0, true, [] as Array[Treasure], null, tr.trench.tile_at(2, [])), "not adjacent reach at level I")
	assert_true(tr.carried.is_empty())


func test_no_second_item_below_strength_five_or_above_it_at_level_one():
	var low := _stack_run(1, [16, 13])
	_salvage_in_slot(low, 4) # S=4
	assert_false(low.play_salvage(4, 0, true, [] as Array[Treasure], null, low.current_tile()))
	var high := _stack_run(1, [16, 13])
	high.conveyor.batteries = 1
	assert_false(high.play_salvage(5, 1, true, [] as Array[Treasure], null, high.current_tile()), "S=6 gets the battery, not a second item")


func test_strength_six_gives_a_battery_and_exempts_the_new_loot_from_this_turns_drain():
	var heavy := _loot(3, 13) # O2 penalty 2
	var tr := Factory.resolver_on(_trench({5: heavy}), 5)
	_salvage_in_slot(tr, 5)
	tr.conveyor.batteries = 1
	assert_true(tr.play_salvage(5, 1, true)) # S=6
	assert_eq(tr.conveyor.batteries, 1, "spent 1, earned 1")
	assert_eq(tr.turn_o2_drain(), 1, "this turn the new loot is free")
	tr.o2 = 10
	tr.apply_oxygen_drain()
	assert_eq(tr.o2, 9)
	assert_eq(tr.turn_o2_drain(), 3, "next turn it drains again")


func test_strength_five_does_not_exempt_the_drain():
	var tr := Factory.resolver_on(_trench({5: _loot(3, 13)}), 5)
	_salvage_in_slot(tr, 5)
	assert_true(tr.play_salvage(5, 0, true))
	assert_eq(tr.turn_o2_drain(), 3)


func test_level_two_strength_five_takes_two_treasures_and_a_battery():
	var tr := _stack_run(2, [16, 13])
	assert_true(tr.play_salvage(5, 0, true, [] as Array[Treasure], null, tr.current_tile()))
	assert_eq(tr.carried.map(func(t): return t.points), [16, 13])
	assert_eq(tr.conveyor.batteries, 1)


func test_level_two_second_item_can_come_from_an_adjacent_tile():
	var tr := Factory.resolver_on(_trench({5: _loot(2, 8), 6: _loot(2, 9)}), 5)
	tr.run.card_levels[SALVAGE] = 2
	_salvage_in_slot(tr, 5)
	assert_true(tr.play_salvage(5, 0, true, [] as Array[Treasure], null, tr.trench.tile_at(6, [])))
	assert_eq(tr.carried.size(), 2)
	assert_eq(tr.conveyor.batteries, 1)


func test_level_two_second_item_is_refused_below_five_or_when_there_is_none():
	var low := _stack_run(2, [16, 13])
	_salvage_in_slot(low, 4)
	assert_false(low.play_salvage(4, 0, true, [] as Array[Treasure], null, low.current_tile()), "S=4")
	var bare := Factory.resolver_on(_trench({5: _loot()}), 5)
	bare.run.card_levels[SALVAGE] = 2
	_salvage_in_slot(bare, 5)
	assert_false(bare.play_salvage(5, 0, true, [] as Array[Treasure], null, bare.current_tile()), "nothing second underfoot")
	assert_true(bare.carried.is_empty())


func test_hot_swap_cannot_be_combined_with_a_second_item():
	var tr := _stack_run(2, [16, 13])
	var mine := _loot(1, 3)
	tr.set_carried([mine] as Array[Treasure])
	assert_false(tr.play_salvage(5, 0, true, [mine] as Array[Treasure], null, tr.current_tile()))


func test_bonuses_need_a_grab():
	var tr := Factory.resolver_on(_trench({}), 5)
	_salvage_in_slot(tr, 5)
	var haul := Factory.weighted(1)
	tr.set_carried(haul)
	assert_true(tr.play_salvage(5, 0, false, haul))
	assert_eq(tr.conveyor.batteries, 0, "a drop earns nothing")
