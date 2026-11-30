extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const PROPS := ConveyorState.ID_PROPELLERS
const TOW := ConveyorState.ID_TOW
const SALVAGE := ConveyorState.ID_SALVAGE


func test_propellers_l2_matches_gdd_table():
	# GDD §2 L2 columns: W = 0 / 1 / 2 / 3
	var table := {
		1: [2, 1, 0, 0],
		2: [3, 2, 1, 0],
		3: [4, 3, 2, 1],
		4: [5, 4, 3, 2],
		5: [6, 5, 4, 3],
		6: [7, 6, 5, 4],
		7: [8, 7, 6, 5],
	}
	for s in table:
		for w in 4:
			assert_eq(ActionCards.propellers_move_spaces(s, w, 2), table[s][w], "S=%d W=%d" % [s, w])


func test_tow_cable_l2_ascends_half_strength_plus_one():
	var expected := {1: 1, 2: 2, 3: 2, 4: 3, 5: 3, 6: 4, 7: 4}
	for s in expected:
		assert_eq(ActionCards.tow_cable_ascend_spaces(s, 2), expected[s], "S=%d" % s)


func test_salvage_l2_lifts_one_tier_higher():
	var expected := {1: 2, 2: 3, 3: 4, 4: 4, 5: 4}
	for s in expected:
		assert_eq(ActionCards.salvage_max_tier(s, 2), expected[s], "S=%d" % s)


func test_current_cut_needs_propellers_l2_at_strength_four():
	assert_true(ActionCards.propellers_cuts_currents(4, 2))
	assert_false(ActionCards.propellers_cuts_currents(3, 2))
	assert_false(ActionCards.propellers_cuts_currents(7, 1))


func _trench(rows: int, current_at: int = 0, dir: int = 0, strength: int = 0, loot_at: int = 0, loot: Treasure = null) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, rows + 1):
		if d == current_at:
			g.add_row(TrenchTile.with_current(dir, strength))
		elif d == loot_at and loot != null:
			g.add_row(TrenchTile.with_treasure(loot))
		else:
			g.add_row(TrenchTile.plain())
	return g


func test_propellers_l2_moves_one_further():
	var tr := Factory.resolver_on(_trench(24), 5)
	tr.set_carried(Factory.weighted(2))
	tr.run.card_levels[PROPS] = 2
	assert_false(tr.play_propellers(5, 0, Direction.DOWN, 5))
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 4), "S=5, W=2 -> 5+1-2 = 4")
	assert_eq(tr.depth, 9)


func test_twin_turbines_current_cut_ignores_the_push_at_strength_four():
	var tr := Factory.resolver_on(_trench(24, 8, Direction.DOWN, 2), 5)
	tr.run.card_levels[PROPS] = 2
	tr.conveyor.batteries = 1
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 3)) # S=5 >= 4
	tr.resolve_environment()
	assert_eq(tr.depth, 8, "stays on the current tile")


func test_level_one_propellers_is_still_pushed():
	var tr := Factory.resolver_on(_trench(24, 8, Direction.DOWN, 2), 5)
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 3))
	tr.resolve_environment()
	assert_eq(tr.depth, 10)


func test_current_cut_lasts_one_turn_only():
	var tr := Factory.resolver_on(_trench(24, 8, Direction.DOWN, 1), 5)
	tr.run.card_levels[PROPS] = 2
	assert_true(tr.play_propellers(5, 0, Direction.DOWN, 3))
	tr.resolve_environment()
	assert_eq(tr.depth, 8)
	tr.resolve_environment() # a later turn on the same tile, no Current Cut played
	assert_eq(tr.depth, 9)


func _tow_in_slot_5(tr: TurnResolver) -> void:
	tr.conveyor.slots = [
		ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR,
		PROPS, TOW,
	] as Array[String]


func test_power_winch_ascends_more_and_ignores_down_currents():
	var tr := Factory.resolver_on(_trench(24, 6, Direction.DOWN, 2), 9)
	tr.run.card_levels[TOW] = 2
	_tow_in_slot_5(tr)
	assert_false(tr.play_tow_cable(5, 0, 4))
	assert_true(tr.play_tow_cable(5, 0, 3), "S=5 -> floor(5/2)+1 = 3")
	tr.resolve_environment()
	assert_eq(tr.depth, 6, "landed on a down-current but is not pushed")


func test_power_winch_is_still_carried_by_up_currents():
	var tr := Factory.resolver_on(_trench(24, 6, Direction.UP, 1), 9)
	tr.run.card_levels[TOW] = 2
	_tow_in_slot_5(tr)
	assert_true(tr.play_tow_cable(5, 0, 3))
	tr.resolve_environment()
	assert_eq(tr.depth, 5)


func test_quick_hook_grabs_the_treasure_underfoot_any_tier_before_ascending():
	var loot := Treasure.of_tier(4, 22)
	var tr := Factory.resolver_on(_trench(24, 0, 0, 0, 9, loot), 9)
	tr.run.card_levels[TOW] = 2
	_tow_in_slot_5(tr)
	assert_true(tr.play_tow_cable(5, 0, 3, ActionCards.QUICK_HOOK_GRAB))
	assert_eq(tr.carried, [loot] as Array[Treasure])
	assert_eq(tr.depth, 6)


func test_quick_hook_can_gain_a_battery_instead_capped_at_five():
	var tr := Factory.resolver_on(_trench(24), 9)
	tr.run.card_levels[TOW] = 2
	_tow_in_slot_5(tr)
	tr.conveyor.batteries = 5
	assert_true(tr.play_tow_cable(5, 0, 1, ActionCards.QUICK_HOOK_BATTERY))
	assert_eq(tr.conveyor.batteries, 5)
	_tow_in_slot_5(tr)
	tr.conveyor.batteries = 2
	assert_true(tr.play_tow_cable(5, 0, 1, ActionCards.QUICK_HOOK_BATTERY))
	assert_eq(tr.conveyor.batteries, 3)


func test_quick_hook_needs_level_two_and_strength_four_and_something_to_grab():
	var loot := Treasure.of_tier(1, 3)
	var level_one := Factory.resolver_on(_trench(24, 0, 0, 0, 9, loot), 9)
	_tow_in_slot_5(level_one)
	assert_false(level_one.play_tow_cable(5, 0, 1, ActionCards.QUICK_HOOK_GRAB), "needs level II")
	var low := Factory.resolver_on(_trench(24, 0, 0, 0, 9, loot), 9)
	low.run.card_levels[TOW] = 2
	assert_false(low.play_tow_cable(1, 0, 1, ActionCards.QUICK_HOOK_GRAB), "S=1 < 4")
	var bare := Factory.resolver_on(_trench(24), 9)
	bare.run.card_levels[TOW] = 2
	_tow_in_slot_5(bare)
	assert_false(bare.play_tow_cable(5, 0, 1, ActionCards.QUICK_HOOK_GRAB), "nothing underfoot")
	assert_eq(bare.depth, 9)


func test_hydraulic_claw_grabs_a_tier_above_level_one():
	var tr := Factory.resolver_on(_trench(10, 0, 0, 0, 5, Treasure.of_tier(4, 20)), 5)
	tr.run.card_levels[SALVAGE] = 2
	assert_true(tr.play_salvage(3, 0, true), "S=3 -> min(4, 3+1) = 4")


func test_hot_swap_trades_a_carried_treasure_for_the_one_underfoot():
	var heavy := Treasure.of_tier(2, 8)
	var prize := Treasure.of_tier(3, 14)
	var tr := Factory.resolver_on(_trench(10, 0, 0, 0, 5, prize), 5)
	tr.run.card_levels[SALVAGE] = 2
	tr.set_carried([heavy] as Array[Treasure])
	assert_true(tr.play_salvage(3, 0, true, [heavy] as Array[Treasure]))
	assert_eq(tr.carried, [prize] as Array[Treasure])
	assert_eq(tr.trench.tile_at(5, tr.lane_choices).treasures, [heavy] as Array[Treasure])


func test_hot_swap_is_a_level_two_ability_and_drops_exactly_one():
	var heavy := Factory.weighted(2)
	var prize := Treasure.of_tier(1, 3)
	var level_one := Factory.resolver_on(_trench(10, 0, 0, 0, 5, prize), 5)
	level_one.set_carried(heavy)
	assert_false(level_one.play_salvage(3, 0, true, [heavy[0]] as Array[Treasure]))
	var level_two := Factory.resolver_on(_trench(10, 0, 0, 0, 5, prize), 5)
	level_two.run.card_levels[SALVAGE] = 2
	level_two.set_carried(heavy)
	assert_false(level_two.play_salvage(3, 0, true, heavy), "swap drops one, not two")
	assert_eq(level_two.carried.size(), 2)
