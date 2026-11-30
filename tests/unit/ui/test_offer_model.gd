extends GutTest

const A := Gadgets.CONVEYOR_CLUTCH
const B := Gadgets.REVERSE_GEAR
const C := Gadgets.BALLAST_BALLOON
const D := Gadgets.HYDRO_ANCHOR


func _session_with_offer(options: Array[String], keep: int, hand: Array[String] = []) -> GameSession:
	var s := GameSession.new(2)
	for id in hand:
		s.run.state.hand.add(id)
	s.run.state.hand.offer(options, keep)
	return s


func test_a_new_offer_lists_its_options_with_nothing_kept():
	var s := _session_with_offer([A, B] as Array[String], 1)
	var model := OfferModel.new(s)
	assert_eq(model.options, [A, B] as Array[String])
	assert_eq(model.keep_limit, 1)
	assert_eq(model.kept, [] as Array[int])
	assert_true(model.can_finish(), "declining is allowed")


func test_keeping_is_limited_to_the_offered_count():
	var model := OfferModel.new(_session_with_offer([A, B, C] as Array[String], 2))
	assert_true(model.toggle_keep(0))
	assert_true(model.toggle_keep(2))
	assert_false(model.toggle_keep(1), "only two may be kept")
	assert_true(model.toggle_keep(0), "tapping a kept option un-keeps it")
	assert_eq(model.kept, [2] as Array[int])


func test_finishing_adds_the_kept_gadgets_to_the_hand():
	var s := _session_with_offer([A, B] as Array[String], 1)
	var model := OfferModel.new(s)
	model.toggle_keep(1)
	assert_true(model.finish())
	assert_eq(s.run.state.hand.gadgets, [B] as Array[String])
	assert_eq(s.pending_offer(), [] as Array[String])


func test_a_full_hand_must_discard_before_finishing():
	var s := _session_with_offer([D] as Array[String], 1, [A, B, C] as Array[String])
	var model := OfferModel.new(s)
	assert_eq(model.hand, [A, B, C] as Array[String])
	model.toggle_keep(0)
	assert_false(model.can_finish(), "four gadgets will not fit")
	assert_false(model.finish())
	assert_true(model.toggle_discard(1))
	assert_true(model.can_finish())
	assert_true(model.finish())
	assert_eq(s.run.state.hand.gadgets, [A, C, D] as Array[String])


func test_an_unneeded_discard_is_not_required_and_can_be_toggled_off():
	var model := OfferModel.new(_session_with_offer([D] as Array[String], 1, [A] as Array[String]))
	model.toggle_discard(0)
	assert_eq(model.discarded, [0] as Array[int])
	model.toggle_discard(0)
	assert_eq(model.discarded, [] as Array[int])
	assert_false(model.toggle_discard(9), "no such hand slot")


func test_a_model_can_be_made_for_each_queued_offer_in_turn():
	var s := _session_with_offer([A] as Array[String], 1)
	s.run.state.hand.offer([B] as Array[String], 1)
	var first := OfferModel.new(s)
	first.toggle_keep(0)
	first.finish()
	var second := OfferModel.new(s)
	assert_eq(second.options, [B] as Array[String])
