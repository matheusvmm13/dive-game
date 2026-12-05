extends GutTest

## REQ-UI-005: the plate of a cartridge is its slot number, the strength (plus the Power Cells
## spent on it). Carried weight is a locked rule for Propellers I (REQ-CARD-001), so the card says
## so next to the plate and in the tooltip instead of printing a plate number that is not the slot.

const CARTRIDGE_SCENE := "res://src/ui/components/Cartridge.tscn"
const Factory := preload("res://tests/support/trench_factory.gd")

const ALL_CARDS: Array[StringName] = [
	ConveyorState.ID_TOW,
	ConveyorState.ID_REBREATHER,
	ConveyorState.ID_SALVAGE,
	ConveyorState.ID_SONAR,
	ConveyorState.ID_PROPELLERS,
]


func _session(card: StringName, slot: int, relics: int = 0, vent: int = 0) -> GameSession:
	var s := GameSession.new(3)
	var order: Array[String] = []
	for other in ALL_CARDS:
		if other != card:
			order.append(String(other))
	order.insert(slot - 1, String(card))
	s.resolver().conveyor.slots = order
	s.resolver().set_carried(Factory.loot(relics))
	s.resolver().weight_penalty = vent
	return s


func _cartridge(view: CardView) -> Cartridge:
	var cartridge := (load(CARTRIDGE_SCENE) as PackedScene).instantiate() as Cartridge
	add_child_autofree(cartridge)
	cartridge.set_view(view)
	return cartridge


func test_every_cartridge_plate_is_its_slot_number_with_nothing_carried():
	for slot in range(1, 6):
		for card in ALL_CARDS:
			var s := _session(card, slot)
			var view := CardView.for_slot(s, slot)
			assert_eq(view.card_id, String(card))
			assert_eq(view.strength, slot, "%s in slot %d: strength" % [card, slot])
			assert_eq(view.power, slot, "%s in slot %d: power" % [card, slot])
			assert_eq(view.penalty, 0)
			assert_eq(_cartridge(view).slot_plate.text, str(slot), "%s in slot %d: plate" % [card, slot])


func test_the_plate_adds_the_power_cells_spent_on_the_selected_card():
	for slot in range(1, 6):
		for card in ALL_CARDS:
			var s := _session(card, slot)
			s.resolver().conveyor.power_cells = 3
			s.planner.tap_card(slot)
			s.planner.set_power_cells(2)
			var view := CardView.for_slot(s, slot)
			assert_eq(view.strength, slot + 2, "%s in slot %d with 2 cells" % [card, slot])
			assert_eq(_cartridge(view).slot_plate.text, str(slot + 2))


func test_propellers_in_slot_three_with_two_relics_keep_plate_three_and_name_the_weight():
	var s := _session(ConveyorState.ID_PROPELLERS, 3, 2)
	var view := CardView.for_slot(s, 3)
	assert_eq(view.strength, 3, "the plate is the slot")
	assert_eq(view.power, 1, "what the card can move is slot minus weight")
	assert_eq(view.penalty, 2)
	var cartridge := _cartridge(view)
	assert_eq(cartridge.slot_plate.text, "3")
	assert_true(cartridge.level_tag.visible, "the weight is shown on the card")
	assert_eq(cartridge.level_tag.text, "-2")
	assert_string_contains(view.body, "Slot 3. Power 3.")
	assert_string_contains(view.body, "Carried weight takes 2, so it moves at most 1.")


func test_propellers_one_shows_the_weight_in_every_slot_and_it_matches_what_the_move_resolver_allows():
	for slot in range(1, 6):
		for relics in range(0, 5):
			for vent in range(0, 2):
				var s := _session(ConveyorState.ID_PROPELLERS, slot, relics, vent)
				var view := CardView.for_slot(s, slot)
				var label := "slot %d, %d relics, vent %d" % [slot, relics, vent]
				assert_eq(view.strength, slot, label)
				var dive := s.resolver()
				var go := func(spaces: int) -> bool:
					return TurnMachine.simulate(dive, TurnAction.propellers(slot, 0, Direction.DOWN, spaces)).legal
				assert_true(go.call(view.power), label + ": the printed reach is legal")
				assert_false(go.call(view.power + 1), label + ": one more is refused")
				var cartridge := _cartridge(view)
				assert_eq(cartridge.slot_plate.text, str(slot), label)
				assert_eq(cartridge.level_tag.visible, view.penalty > 0, label)
				if view.penalty > 0:
					assert_eq(cartridge.level_tag.text, "-%d" % view.penalty, label)


func test_propellers_two_and_other_cards_show_no_weight_tag():
	var s := _session(ConveyorState.ID_PROPELLERS, 3, 3, 1)
	s.run.state.card_levels[ConveyorState.ID_PROPELLERS] = RunState.LEVEL_II
	var view := CardView.for_slot(s, 3)
	assert_eq([view.strength, view.power, view.penalty], [3, 3, 0])
	var cartridge := _cartridge(view)
	assert_true(cartridge.level_tag.visible)
	assert_eq(cartridge.level_tag.text, "II", "Level II keeps its own tag")
	for card in [ConveyorState.ID_TOW, ConveyorState.ID_REBREATHER, ConveyorState.ID_SALVAGE, ConveyorState.ID_SONAR]:
		var heavy := _session(card, 3, 3, 1)
		var heavy_view := CardView.for_slot(heavy, 3)
		assert_eq([heavy_view.strength, heavy_view.power, heavy_view.penalty], [3, 3, 0], "%s ignores weight" % card)
		assert_false(_cartridge(heavy_view).level_tag.visible)
