extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _dive(spec: String = "......", depth: int = 0) -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	tr.start_dive()
	tr.depth = depth
	return tr


# --- starting a dive ---------------------------------------------------------

func test_a_dive_starts_at_the_submarine_with_full_oxygen():
	var tr := _dive()
	assert_eq([tr.depth, tr.o2, tr.extracted, tr.blacked_out], [0, 25, false, false])
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_suit_boosts_raise_starting_oxygen_and_the_battery_cap():
	var tr := TurnResolver.new()
	tr.run.max_o2_bonus = 3
	tr.run.power_cell_slot_bonus = 1
	tr.set_trench(Factory.trench("..."))
	tr.start_dive()
	assert_eq(tr.o2, 28)
	assert_eq(tr.max_o2(), 28)
	assert_eq(tr.conveyor.max_power_cells, 4)


func test_batteries_carry_between_dives_but_never_beyond_the_cap():
	var tr := _dive()
	tr.conveyor.power_cells = 3
	tr.start_dive()
	assert_eq(tr.conveyor.power_cells, 3)


func test_the_capacitor_module_tops_batteries_up_to_two_at_dive_start():
	var tr := TurnResolver.new()
	tr.run.modules.append(SuitModules.CAPACITOR_HARNESS)
	tr.set_trench(Factory.trench("..."))
	tr.start_dive()
	assert_eq(tr.conveyor.power_cells, 2)


# --- step 1: oxygen drain at the start of the turn --------------------------------

func test_each_turn_costs_one_oxygen_plus_one_per_treasure_carried():
	var tr := _dive()
	assert_eq(tr.next_turn_drain(), 1)
	assert_eq(tr.begin_turn(), TurnResolver.OUTCOME_OK)
	assert_eq(tr.o2, 24)
	tr.set_carried(Factory.loot(2))
	assert_eq(tr.next_turn_drain(), 3)
	tr.begin_turn()
	assert_eq(tr.o2, 21)


func test_reaching_zero_oxygen_is_an_immediate_blackout():
	var tr := _dive()
	tr.o2 = 3
	tr.set_carried(Factory.loot(2))
	assert_eq(tr.begin_turn(), TurnResolver.OUTCOME_BLACKOUT)
	assert_eq(tr.o2, 0)
	assert_true(tr.blacked_out)


func test_one_oxygen_left_survives_a_plain_turn():
	var tr := _dive()
	tr.o2 = 2
	assert_eq(tr.begin_turn(), TurnResolver.OUTCOME_OK)
	assert_eq(tr.o2, 1)


func test_a_finished_dive_does_not_drain_again():
	var tr := _dive()
	tr.extracted = true
	tr.begin_turn()
	assert_eq(tr.o2, 25)


func test_a_ballasted_treasure_drains_nothing():
	var tr := _dive()
	var loot := Factory.loot(2)
	loot[0].o2_free = true
	tr.set_carried(loot)
	assert_eq(tr.next_turn_drain(), 2)


func test_the_vent_weight_penalty_arrives_with_the_next_turn_and_lasts_one_turn():
	var tr := _dive()
	tr.weight_penalty_next = 1
	assert_eq(tr.weight_penalty, 0)
	tr.begin_turn()
	assert_eq(tr.weight_penalty, 1)
	assert_eq(tr.weight_penalty_next, 0)
	tr.begin_turn()
	assert_eq(tr.weight_penalty, 0)


func test_the_flag_to_ignore_treasure_drain_applies_to_exactly_one_turn():
	var tr := _dive()
	tr.set_carried(Factory.loot(3))
	tr.ignore_drain_next = true
	assert_eq(tr.next_turn_drain(), 1)
	tr.begin_turn()
	assert_eq(tr.o2, 24)
	assert_false(tr.ignore_drain_next)
	assert_eq(tr.next_turn_drain(), 4)


# --- backpack ---------------------------------------------------------------------

func test_the_backpack_has_three_slots_and_each_loose_treasure_fills_one():
	var tr := _dive()
	tr.set_carried(Factory.loot(2))
	assert_eq(tr.backpack_slots_used(), 2)
	assert_true(tr.backpack_has_room())
	tr.set_carried(Factory.loot(3))
	assert_false(tr.backpack_has_room())


func test_a_ruin_stack_fills_one_slot_however_many_treasures_it_holds():
	var tr := _dive()
	var carried := Factory.loot(4)
	for i in 3:
		carried[i].stacked = true
	tr.set_carried(carried)
	assert_eq(tr.backpack_slots_used(), 2, "one slot for the stack plus the loose treasure")
	assert_eq(tr.next_turn_drain(), 5, "but every treasure inside still drains")


func test_carried_weight_counts_every_treasure_and_honours_ballast():
	var tr := _dive()
	var loot := Factory.loot(3)
	loot[0].weightless = true
	tr.set_carried(loot)
	assert_eq(tr.carried_weight(), 2)


func test_req_loop_002_lost_loot_relics_count_for_drain():
	var tr := _dive()
	var pile := Factory.loot(2)
	for relic in pile:
		relic.stacked = true
	tr.set_carried(pile)
	assert_eq(tr.next_turn_drain(), 3, "a carried stack of 2 relics drains 2 on top of the base 1")
	var drains: Array[int] = []
	for count in [0, 1, 3]:
		tr.set_carried(Factory.loot(count))
		drains.append(tr.next_turn_drain())
	assert_eq(drains, [1, 2, 4])


func test_req_loop_005_dive_two_starts_with_defaults():
	var tr := _dive()
	for dive in [1, 2]:
		assert_eq([tr.depth, tr.o2, tr.extracted, tr.blacked_out], [0, 25, false, false], "dive %d" % dive)
		assert_eq(tr.backpack_slots_used(), 0, "dive %d" % dive)
		assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER, "dive %d" % dive)
		tr.set_carried(Factory.loot(2))
		tr.o2 = 3
		tr.depth = 4
		tr.blacked_out = true
		tr.start_dive()
