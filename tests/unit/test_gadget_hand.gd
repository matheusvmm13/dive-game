extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const A := Gadgets.CONVEYOR_CLUTCH
const B := Gadgets.REVERSE_GEAR
const C := Gadgets.BALLAST_BALLOON
const D := Gadgets.HYDRO_ANCHOR


func test_there_are_eight_distinct_gadgets():
	assert_eq(Gadgets.ALL.size(), 8)
	var seen := {}
	for id in Gadgets.ALL:
		seen[id] = true
	assert_eq(seen.size(), 8)


func test_hand_holds_at_most_three_gadgets():
	var hand := GadgetHand.new()
	assert_true(hand.add(A))
	assert_true(hand.add(B))
	assert_true(hand.add(C))
	assert_false(hand.add(D))
	assert_eq(hand.gadgets, [A, B, C] as Array[String])


func test_remove_burns_one_copy():
	var hand := GadgetHand.new()
	hand.add(A)
	hand.add(A)
	assert_true(hand.remove(A))
	assert_eq(hand.gadgets, [A] as Array[String])
	assert_false(hand.remove(B))


func test_offer_keep_one_of_two():
	var hand := GadgetHand.new()
	hand.offer([A, B] as Array[String], 1)
	assert_true(hand.has_pending_offer())
	assert_true(hand.choose([1] as Array[int]))
	assert_eq(hand.gadgets, [B] as Array[String])
	assert_false(hand.has_pending_offer())


func test_offer_allows_keeping_fewer_than_the_limit_including_none():
	var hand := GadgetHand.new()
	hand.offer([A, B, C] as Array[String], 2)
	assert_true(hand.choose([] as Array[int]), "declining is allowed")
	assert_true(hand.gadgets.is_empty())


func test_choose_rejects_too_many_duplicates_and_bad_indices():
	var hand := GadgetHand.new()
	hand.offer([A, B, C] as Array[String], 2)
	assert_false(hand.choose([0, 1, 2] as Array[int]), "keep 2 at most")
	assert_false(hand.choose([1, 1] as Array[int]), "duplicate")
	assert_false(hand.choose([3] as Array[int]), "no such option")
	assert_false(hand.choose([-1] as Array[int]))
	assert_true(hand.has_pending_offer(), "a refused choice leaves the offer open")
	assert_true(hand.gadgets.is_empty())


func test_a_full_hand_must_discard_to_keep_more():
	var hand := GadgetHand.new()
	hand.add(A)
	hand.add(A)
	hand.add(B)
	hand.offer([C] as Array[String], 1)
	assert_false(hand.choose([0] as Array[int]), "would be four")
	assert_true(hand.choose([0] as Array[int], [1] as Array[int]), "discard hand slot 1 to make room")
	assert_eq(hand.gadgets, [A, B, C] as Array[String])


func test_discard_indices_are_validated():
	var hand := GadgetHand.new()
	hand.add(A)
	hand.offer([B] as Array[String], 1)
	assert_false(hand.choose([0] as Array[int], [5] as Array[int]))
	assert_false(hand.choose([0] as Array[int], [0, 0] as Array[int]))
	assert_eq(hand.gadgets, [A] as Array[String])


func test_offers_queue_and_resolve_in_order():
	var hand := GadgetHand.new()
	hand.offer([A] as Array[String], 1)
	hand.offer([B] as Array[String], 1)
	assert_eq(hand.pending_offer_count(), 2)
	assert_eq(hand.current_offer(), [A] as Array[String])
	hand.choose([0] as Array[int])
	assert_eq(hand.current_offer(), [B] as Array[String])
	hand.choose([0] as Array[int])
	assert_eq(hand.gadgets, [A, B] as Array[String])


func test_choose_without_an_offer_is_refused():
	assert_false(GadgetHand.new().choose([] as Array[int]))


func test_the_hand_belongs_to_the_run_and_survives_between_dives():
	var run := RunLoop.new(Factory.straight(4))
	run.state.hand.add(A)
	run.begin_dive()
	run.resolver.resolve_arrival_at_sub()
	run.end_dive()
	run.begin_dive()
	assert_eq(run.state.hand.gadgets, [A] as Array[String])


func test_the_deck_turns_a_draw_signal_into_a_random_offer():
	var tr := Factory.resolver_on(Factory.straight(4), 0)
	var deck := GadgetDeck.new(11)
	deck.attach(tr)
	tr.gadgets_drawn.emit(2, 1)
	assert_true(tr.run.hand.has_pending_offer())
	var options := tr.run.hand.current_offer()
	assert_eq(options.size(), 2)
	for id in options:
		assert_true(Gadgets.ALL.has(id))


func test_the_deck_is_deterministic_for_a_seed():
	var offers := []
	for _i in 2:
		var tr := Factory.resolver_on(Factory.straight(4), 0)
		GadgetDeck.new(5).attach(tr)
		tr.gadgets_drawn.emit(3, 2)
		offers.append(tr.run.hand.current_offer())
	assert_eq(offers[0], offers[1])


func test_a_sonar_play_feeds_the_hand_through_the_deck():
	var run := RunLoop.new(Factory.straight(6), 3)
	run.begin_dive()
	run.resolver.depth = 2
	assert_true(run.resolver.play_sonar(4, 0)) # S=4 L1 -> draw 1, keep 1
	assert_eq(run.state.hand.current_offer().size(), 1)
	assert_true(run.state.hand.choose([0] as Array[int]))
	assert_eq(run.state.hand.gadgets.size(), 1)
