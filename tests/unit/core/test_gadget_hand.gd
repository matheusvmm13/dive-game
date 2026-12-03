extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const A := Tools.CONVEYOR_CLUTCH
const B := Tools.REVERSE_GEAR
const C := Tools.BALLAST_BALLOON
const D := Tools.HYDRO_ANCHOR


func test_there_are_eight_distinct_gadgets():
	assert_eq(Tools.ALL.size(), 12)
	var seen := {}
	for id in Tools.ALL:
		seen[id] = true
	assert_eq(seen.size(), 12)


func test_hand_holds_at_most_three_gadgets():
	var hand := ToolHand.new()
	assert_true(hand.add(A))
	assert_true(hand.add(B))
	assert_true(hand.add(C))
	assert_false(hand.add(D))
	assert_eq(hand.tools, [A, B, C] as Array[String])


func test_remove_burns_one_copy():
	var hand := ToolHand.new()
	hand.add(A)
	hand.add(A)
	assert_true(hand.remove(A))
	assert_eq(hand.tools, [A] as Array[String])
	assert_false(hand.remove(B))


func test_offer_keep_one_of_two():
	var hand := ToolHand.new()
	hand.offer([A, B] as Array[String], 1)
	assert_true(hand.has_pending_offer())
	assert_true(hand.choose([1] as Array[int]))
	assert_eq(hand.tools, [B] as Array[String])
	assert_false(hand.has_pending_offer())


func test_offer_allows_keeping_fewer_than_the_limit_including_none():
	var hand := ToolHand.new()
	hand.offer([A, B, C] as Array[String], 2)
	assert_true(hand.choose([] as Array[int]), "declining is allowed")
	assert_true(hand.tools.is_empty())


func test_choose_rejects_too_many_duplicates_and_bad_indices():
	var hand := ToolHand.new()
	hand.offer([A, B, C] as Array[String], 2)
	assert_false(hand.choose([0, 1, 2] as Array[int]), "keep 2 at most")
	assert_false(hand.choose([1, 1] as Array[int]), "duplicate")
	assert_false(hand.choose([3] as Array[int]), "no such option")
	assert_false(hand.choose([-1] as Array[int]))
	assert_true(hand.has_pending_offer(), "a refused choice leaves the offer open")
	assert_true(hand.tools.is_empty())


func test_a_full_hand_must_discard_to_keep_more():
	var hand := ToolHand.new()
	hand.add(A)
	hand.add(A)
	hand.add(B)
	hand.offer([C] as Array[String], 1)
	assert_false(hand.choose([0] as Array[int]), "would be four")
	assert_true(hand.choose([0] as Array[int], [1] as Array[int]), "discard hand slot 1 to make room")
	assert_eq(hand.tools, [A, B, C] as Array[String])


func test_discard_indices_are_validated():
	var hand := ToolHand.new()
	hand.add(A)
	hand.offer([B] as Array[String], 1)
	assert_false(hand.choose([0] as Array[int], [5] as Array[int]))
	assert_false(hand.choose([0] as Array[int], [0, 0] as Array[int]))
	assert_eq(hand.tools, [A] as Array[String])


func test_offers_queue_and_resolve_in_order():
	var hand := ToolHand.new()
	hand.offer([A] as Array[String], 1)
	hand.offer([B] as Array[String], 1)
	assert_eq(hand.pending_offer_count(), 2)
	assert_eq(hand.current_offer(), [A] as Array[String])
	hand.choose([0] as Array[int])
	assert_eq(hand.current_offer(), [B] as Array[String])
	hand.choose([0] as Array[int])
	assert_eq(hand.tools, [A, B] as Array[String])


func test_choose_without_an_offer_is_refused():
	assert_false(ToolHand.new().choose([] as Array[int]))


func test_the_deck_turns_a_draw_signal_into_a_random_offer():
	var tr := TurnResolver.new()
	var deck := ToolDeck.new(11)
	deck.attach(tr)
	tr.tools_drawn.emit(2, 1)
	assert_true(tr.run.hand.has_pending_offer())
	var options := tr.run.hand.current_offer()
	assert_eq(options.size(), 2)
	for id in options:
		assert_true(Tools.ALL.has(id))


func test_the_deck_is_deterministic_for_a_seed():
	var offers := []
	for _i in 2:
		var tr := TurnResolver.new()
		ToolDeck.new(5).attach(tr)
		tr.tools_drawn.emit(3, 2)
		offers.append(tr.run.hand.current_offer())
	assert_eq(offers[0], offers[1])


func test_the_deck_can_draw_from_the_common_or_rare_pool_only():
	var deck := ToolDeck.new(3)
	for _i in 20:
		assert_true(Tools.COMMON.has(StringName(deck.draw_one(Tools.as_strings(Tools.COMMON)))))
		assert_true(Tools.RARE.has(StringName(deck.draw_one(Tools.as_strings(Tools.RARE)))))


func test_a_level_two_salvage_pickup_feeds_the_hand_through_the_deck():
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench("..4"))
	tr.run.card_levels[ConveyorState.ID_SALVAGE] = 2
	tr.start_dive()
	tr.depth = 3
	ToolDeck.new(2).attach(tr)
	SalvageCard.play_pickup(tr, 2)
	assert_eq(tr.run.hand.current_offer().size(), 1)
	assert_true(tr.run.hand.choose([0] as Array[int]))
	assert_eq(tr.run.hand.tools.size(), 1)


func test_req_tool_006_salvage_draw_offers_unlocked_tool():
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench("..4"))
	tr.run.card_levels[ConveyorState.ID_SALVAGE] = 2
	tr.run.unlocked_tools = ToolUnlocks.fresh()
	tr.start_dive()
	tr.depth = 3
	ToolDeck.new(2).attach(tr)
	SalvageCard.play_pickup(tr, 2)
	var offer := tr.run.hand.current_offer()
	assert_eq(offer.size(), 1)
	assert_true(tr.run.unlocked_tools.has(offer[0]), offer[0])


func test_gadgets_split_into_common_and_rare_tiers_covering_every_gadget():
	var all := Tools.COMMON + Tools.RARE
	all.sort()
	var expected := Tools.ALL.duplicate()
	expected.sort()
	assert_eq(all, expected)
	assert_eq(Tools.COMMON.size(), 6)
	assert_eq(Tools.RARE.size(), 6)


func test_req_tool_001_twelve_tools_six_common_six_rare():
	assert_eq(Tools.ALL.size(), 12)
	assert_eq(Tools.COMMON.size(), 6)
	assert_eq(Tools.RARE.size(), 6)
	var seen := {}
	for id in Tools.ALL:
		assert_false(seen.has(id), id)
		seen[id] = true
	for id in Tools.COMMON + Tools.RARE:
		assert_true(seen.has(id))


func test_req_tool_003_hand_clears_at_stratum_end():
	var fresh := RunLoop.new(Factory.trench("."), StratumConfig.new(), 1)
	assert_eq(fresh.state.hand.tools.size(), 0, "a run starts with an empty hand")
	var loop := RunLoop.new(Factory.trench("."), StratumConfig.new(), 4)
	loop.state.run_seed = 4
	loop.state.stratum_index = 2
	assert_true(loop.state.hand.add(Tools.SPARE_TANK))
	loop.phase = RunLoop.Phase.WON
	assert_true(loop.advance_stratum())
	assert_eq(loop.state.hand.tools.size(), 0)
