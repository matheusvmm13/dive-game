extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_a_dive_clone_shares_nothing_with_the_original():
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(".c5>v"))
	tr.start_dive()
	tr.run.hand.add(Gadgets.REVERSE_GEAR)
	tr.set_carried(Factory.loot(2))
	tr.weight_penalty_next = 1
	tr.ignore_drain_next = true
	var copy := DiveClone.of(tr)
	copy.depth = 4
	copy.o2 = 3
	copy.carried[0].weightless = true
	copy.trench.tile_at(2).smash()
	copy.trench.tile_at(3).revealed = true
	copy.conveyor.flush()
	copy.run.hand.remove(Gadgets.REVERSE_GEAR)
	assert_eq([tr.depth, tr.o2], [0, 25])
	assert_false(tr.carried[0].weightless)
	assert_true(tr.trench.tile_at(2).has_coral)
	assert_false(tr.trench.tile_at(3).revealed)
	assert_eq(tr.conveyor.power_cells, 0)
	assert_true(tr.run.hand.has(Gadgets.REVERSE_GEAR))


func test_a_dive_clone_copies_every_rule_state_field():
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench("...."))
	tr.start_dive()
	tr.depth = 2
	tr.o2 = 9
	tr.weight_penalty = 1
	tr.weight_penalty_next = 2
	tr.ignore_drain_next = true
	tr.gadget_used_this_turn = true
	tr.magnet_used = true
	tr.turn_number = 4
	tr.conveyor.power_cells = 2
	var copy := DiveClone.of(tr)
	assert_eq([copy.depth, copy.o2, copy.weight_penalty, copy.weight_penalty_next], [2, 9, 1, 2])
	assert_eq([copy.ignore_drain_next, copy.gadget_used_this_turn, copy.magnet_used, copy.turn_number], [true, true, true, 4])
	assert_eq(copy.conveyor.power_cells, 2)


func test_a_stacked_treasure_stays_stacked_in_the_clone():
	var tr := TurnResolver.new()
	var carried := Factory.loot(2)
	carried[0].stacked = true
	tr.set_carried(carried)
	assert_eq(DiveClone.of(tr).backpack_slots_used(), 2)
