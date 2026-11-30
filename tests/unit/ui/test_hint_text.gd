extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _session() -> GameSession:
	return GameSession.new(3)


func test_no_hint_when_nothing_is_selected():
	assert_eq(HintText.for_session(_session()), "")


func test_targeted_cards_ask_for_a_tile():
	var s := _session()
	s.planner.tap_card(5)
	assert_eq(HintText.for_session(s), "Tap a highlighted tile")


func test_a_ready_non_targeted_card_asks_for_confirmation():
	var s := _session()
	s.planner.tap_card(5)
	s.tap_destination(s.planner.destinations().filter(func(d): return d.depth == 1)[0])
	s.planner.tap_card(s.resolver().conveyor.slots.find(ConveyorState.ID_REBREATHER) + 1)
	assert_eq(HintText.for_session(s), "Tap the card again or CONFIRM")


func test_a_refused_card_says_why():
	var s := _session()
	s.planner.tap_card(3) # Salvage with nothing to salvage at the submarine
	assert_eq(HintText.for_session(s), "Can't play that card now")


func test_an_armed_gadget_that_needs_a_target_explains_it():
	var s := _session()
	s.run.state.hand.add(Gadgets.CONVEYOR_CLUTCH)
	s.planner.toggle_gadget(Gadgets.CONVEYOR_CLUTCH)
	assert_eq(HintText.for_session(s), "Tap a slot: it jumps 2 right")


func test_a_previewed_tile_asks_for_a_second_tap_or_confirm():
	var s := _session()
	s.planner.tap_card(5)
	s.planner.focus_destination(s.planner.destinations()[0])
	assert_eq(HintText.for_session(s), "Tap again or CONFIRM to go")
