extends GutTest

## REQ-BELT-002 and REQ-CARD-001: the strength a card plays with is its slot number plus the
## Power Cells spent on it, for every card in every slot. Only Propellers I loses power to
## weight (locked rules section 2); every other card plays at exactly that strength.

const Factory := preload("res://tests/support/trench_factory.gd")

const ALL_CARDS: Array[StringName] = [
	ConveyorState.ID_TOW,
	ConveyorState.ID_REBREATHER,
	ConveyorState.ID_SALVAGE,
	ConveyorState.ID_SONAR,
	ConveyorState.ID_PROPELLERS,
]


func _belt_with(card: StringName, slot: int) -> Array[String]:
	var order: Array[String] = []
	for other in ALL_CARDS:
		if other != card:
			order.append(String(other))
	order.insert(slot - 1, String(card))
	return order


func _dive(spec: String, depth: int, card: StringName, slot: int, cells: int, level: int = 1) -> TurnResolver:
	var tr := Factory.dive(spec, depth)
	tr.conveyor.slots = _belt_with(card, slot)
	tr.conveyor.power_cells = cells
	if level > 1:
		tr.run.card_levels[String(card)] = level
	return tr


func _legal(tr: TurnResolver, action: TurnAction) -> bool:
	return TurnMachine.simulate(tr, action).legal


func test_propellers_in_every_slot_reach_slot_plus_cells_with_nothing_carried():
	for slot in range(1, 6):
		for cells in range(0, 4):
			var tr := _dive("............", 0, ConveyorState.ID_PROPELLERS, slot, cells)
			var reach := slot + cells
			assert_true(_legal(tr, TurnAction.propellers(slot, cells, Direction.DOWN, reach)), "slot %d + %d cells reaches %d" % [slot, cells, reach])
			assert_false(_legal(tr, TurnAction.propellers(slot, cells, Direction.DOWN, reach + 1)), "slot %d + %d cells cannot reach %d" % [slot, cells, reach + 1])


func test_propellers_one_loses_exactly_the_carried_weight_in_every_slot():
	for slot in range(1, 6):
		for relics in range(0, 5):
			for vent in range(0, 2):
				var tr := _dive("............", 0, ConveyorState.ID_PROPELLERS, slot, 0)
				tr.set_carried(Factory.loot(relics))
				tr.weight_penalty = vent
				var expected := maxi(1, slot - relics - vent)
				var label := "slot %d, %d relics, vent %d" % [slot, relics, vent]
				assert_eq(PropellersCard.budget(tr, slot), expected, label)
				assert_true(_legal(tr, TurnAction.propellers(slot, 0, Direction.DOWN, expected)), label + ": the budget is legal")
				assert_false(_legal(tr, TurnAction.propellers(slot, 0, Direction.DOWN, expected + 1)), label + ": one more is refused")


func test_propellers_two_ignore_weight_in_every_slot():
	for slot in range(1, 6):
		var tr := _dive("............", 0, ConveyorState.ID_PROPELLERS, slot, 0, 2)
		tr.set_carried(Factory.loot(3))
		tr.weight_penalty = 1
		assert_true(_legal(tr, TurnAction.propellers(slot, 0, Direction.DOWN, slot)), "slot %d moves slot tiles at Level II" % slot)
		assert_false(_legal(tr, TurnAction.propellers(slot, 0, Direction.DOWN, slot + 1)))


func test_tow_cable_pulls_slot_plus_cells_in_every_slot_and_plus_two_at_level_two():
	for level in [1, 2]:
		var bonus := 2 if level == 2 else 0
		for slot in range(1, 6):
			for cells in range(0, 4):
				var tr := _dive("............", 11, ConveyorState.ID_TOW, slot, cells, level)
				tr.set_carried(Factory.loot(2))
				var pull := slot + cells + bonus
				var label := "level %d, slot %d, %d cells" % [level, slot, cells]
				assert_true(_legal(tr, TurnAction.tow_cable(slot, cells, pull)), label)
				assert_false(_legal(tr, TurnAction.tow_cable(slot, cells, pull + 1)), label + ": one more is refused")


func test_rebreather_restores_slot_plus_cells_in_every_slot():
	for slot in range(1, 6):
		for cells in range(0, 4):
			var tr := _dive("............", 0, ConveyorState.ID_REBREATHER, slot, cells)
			tr.o2 = 5
			var report := TurnMachine.simulate(tr, TurnAction.rebreather(slot, cells))
			assert_true(report.legal)
			assert_eq(report.o2_restored, slot + cells, "slot %d + %d cells" % [slot, cells])


func test_salvage_drop_gives_slot_plus_cells_oxygen_and_plus_two_at_level_two():
	for level in [1, 2]:
		var bonus := 2 if level == 2 else 0
		for slot in range(1, 6):
			for cells in range(0, 4):
				var tr := _dive("............", 3, ConveyorState.ID_SALVAGE, slot, cells, level)
				tr.set_carried(Factory.loot(1))
				tr.o2 = 5
				var report := TurnMachine.simulate(tr, TurnAction.salvage(slot, cells, false, 0))
				assert_true(report.legal)
				var drain_after := 1
				assert_eq(report.after.o2, 5 + slot + cells + bonus - drain_after, "level %d, slot %d, %d cells" % [level, slot, cells])


func test_salvage_pick_up_is_gated_by_slot_plus_cells_in_every_slot():
	for slot in range(1, 6):
		for cells in range(0, 4):
			var reach := slot + cells
			if reach >= 5:
				continue
			for dots in [reach, reach + 1]:
				var tr := _dive(".%d" % dots, 2, ConveyorState.ID_SALVAGE, slot, cells)
				tr.current_tile().revealed = true
				var legal := _legal(tr, TurnAction.salvage(slot, cells, true))
				assert_eq(legal, dots <= reach, "slot %d + %d cells, a revealed %d-dot relic" % [slot, cells, dots])


func test_sonar_reveals_slot_plus_cells_tiles_in_every_slot_and_plus_two_at_level_two():
	for level in [1, 2]:
		var bonus := 2 if level == 2 else 0
		for slot in range(1, 6):
			for cells in range(0, 4):
				var tr := _dive("111111111111", 0, ConveyorState.ID_SONAR, slot, cells, level)
				var report := TurnMachine.simulate(tr, TurnAction.sonar(slot, cells))
				assert_true(report.legal)
				assert_eq(report.revealed_count, slot + cells + bonus, "level %d, slot %d, %d cells" % [level, slot, cells])
