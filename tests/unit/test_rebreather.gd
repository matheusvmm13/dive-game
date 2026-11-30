extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const REB := ConveyorState.ID_REBREATHER


func _resolver(level: int = 1) -> TurnResolver:
	var tr := Factory.resolver_on(Factory.straight(24), 5)
	if level == 2:
		tr.run.card_levels[REB] = 2
	return tr


## Puts Rebreather in `slot` and leaves the other cards in default order.
func _rebreather_in_slot(tr: TurnResolver, slot: int) -> void:
	var others: Array[String] = []
	for id in ConveyorState.DEFAULT_ORDER:
		if id != REB:
			others.append(id)
	others.insert(slot - 1, REB)
	tr.conveyor.slots = others


func test_scrubber_drain_reduction_is_half_strength_rounded_down_at_level_two():
	var expected := {1: 0, 2: 1, 3: 1, 4: 2, 5: 2, 6: 3, 7: 3}
	for s in expected:
		assert_eq(ActionCards.rebreather_drain_reduction(s, 2), expected[s], "S=%d" % s)
		assert_eq(ActionCards.rebreather_drain_reduction(s, 1), 0)


func test_overcharge_converts_two_excess_o2_per_battery_up_to_the_cap():
	assert_eq(ActionCards.rebreather_overcharge_batteries(1, 1), 0)
	assert_eq(ActionCards.rebreather_overcharge_batteries(2, 1), 1)
	assert_eq(ActionCards.rebreather_overcharge_batteries(6, 1), 1, "level I caps at 1")
	assert_eq(ActionCards.rebreather_overcharge_batteries(3, 2), 1)
	assert_eq(ActionCards.rebreather_overcharge_batteries(4, 2), 2)
	assert_eq(ActionCards.rebreather_overcharge_batteries(9, 2), 2, "level II caps at 2")


func test_rebreather_restores_oxygen_equal_to_strength():
	var tr := _resolver()
	tr.o2 = 10
	assert_true(tr.play_rebreather(2, 0))
	assert_eq(tr.o2, 12)
	assert_eq(tr.conveyor.slots[0], REB, "played card slides to slot 1")


func test_oxygen_is_capped_and_the_excess_overcharges_into_a_battery():
	var tr := _resolver()
	tr.o2 = 24
	tr.conveyor.batteries = 1
	assert_true(tr.play_rebreather(2, 1)) # S=3 -> +3, 2 over the cap, spent 1 battery
	assert_eq(tr.o2, 25)
	assert_eq(tr.conveyor.batteries, 1, "spent 1, overcharged +1")


func test_level_one_overcharge_gains_at_most_one_battery_per_turn():
	var tr := _resolver(1)
	tr.o2 = 25
	tr.conveyor.batteries = 2
	assert_true(tr.play_rebreather(2, 2)) # S=4, all 4 excess -> would be 2, capped to 1
	assert_eq(tr.conveyor.batteries, 1, "spent 2, gained 1")


func test_level_two_overcharge_gains_up_to_two_batteries():
	var tr := _resolver(2)
	tr.o2 = 25
	tr.conveyor.batteries = 2
	assert_true(tr.play_rebreather(2, 2))
	assert_eq(tr.conveyor.batteries, 2, "spent 2, gained 2")


func test_overcharge_battery_never_exceeds_the_wallet_cap():
	var tr := _resolver(2)
	tr.o2 = 25
	tr.conveyor.batteries = 5
	assert_true(tr.play_rebreather(2, 0))
	assert_eq(tr.conveyor.batteries, 5)


func test_aux_tank_raises_the_oxygen_cap():
	var tr := _resolver()
	tr.run.gear.append(PassiveGear.AUX_O2_TANK)
	tr.o2 = 28
	assert_true(tr.play_rebreather(2, 0))
	assert_eq(tr.o2, 29)


func test_scrubber_lowers_only_this_turns_drain_at_level_two():
	var tr := _resolver(2)
	tr.set_carried(Factory.weighted(3)) # drain 1 + 3 = 4
	tr.o2 = 10
	tr.conveyor.batteries = 2
	assert_true(tr.play_rebreather(2, 2)) # S=4 -> +4 and -2 drain
	assert_eq(tr.apply_oxygen_drain(), TurnResolver.OUTCOME_OK)
	assert_eq(tr.o2, 14 - 2)
	tr.apply_oxygen_drain()
	assert_eq(tr.o2, 12 - 4, "the reduction was for one turn only")


func test_scrubber_never_drops_the_drain_below_one():
	var tr := _resolver(2)
	tr.o2 = 10
	tr.conveyor.batteries = 2
	assert_true(tr.play_rebreather(2, 2)) # S=4, reduction 2, but drain is already 1
	tr.apply_oxygen_drain()
	assert_eq(tr.o2, 14 - 1)


func test_level_one_has_no_scrubber():
	var tr := _resolver(1)
	tr.set_carried(Factory.weighted(3))
	tr.o2 = 10
	tr.conveyor.batteries = 2
	assert_true(tr.play_rebreather(2, 2))
	tr.apply_oxygen_drain()
	assert_eq(tr.o2, 14 - 4)


func test_vent_purge_clears_temp_weight_at_level_two_only():
	var two := _resolver(2)
	two.temp_weight = 1
	assert_true(two.play_rebreather(2, 0))
	assert_eq(two.temp_weight, 0)
	var one := _resolver(1)
	one.temp_weight = 1
	assert_true(one.play_rebreather(2, 0))
	assert_eq(one.temp_weight, 1)


func test_illegal_plays_change_nothing():
	var tr := _resolver()
	tr.o2 = 10
	tr.conveyor.batteries = 1
	assert_false(tr.play_rebreather(3, 0), "slot 3 holds Salvage")
	assert_false(tr.play_rebreather(2, 2), "only 1 battery held")
	assert_eq(tr.o2, 10)
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)
	assert_eq(tr.conveyor.batteries, 1)


func test_net_oxygen_matches_the_gdd_table_at_drain_four():
	# GDD §2: net O2 at Drain=4 for L1 -> L2, S = 1..7.
	var table := {1: [-3, -3], 2: [-2, -1], 3: [-1, 0], 4: [0, 2], 5: [1, 3], 6: [2, 5], 7: [3, 6]}
	for s in table:
		for level in [1, 2]:
			var tr := _resolver(level)
			tr.set_carried(Factory.weighted(3)) # drain 4
			tr.o2 = 15
			var slot := mini(s, 5)
			_rebreather_in_slot(tr, slot)
			tr.conveyor.batteries = 2
			assert_true(tr.play_rebreather(slot, s - slot), "S=%d L%d" % [s, level])
			tr.apply_oxygen_drain()
			var net := tr.o2 - 15
			assert_eq(net, table[s][level - 1], "S=%d L%d" % [s, level])
