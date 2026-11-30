extends GutTest


func _kinds(cards: Array[RewardCard]) -> Array:
	return cards.map(func(card: RewardCard) -> int: return card.kind)


func _ids(cards: Array[RewardCard]) -> Array:
	return cards.map(func(card: RewardCard) -> String: return card.id)


func test_banked_points_pick_the_reward_band():
	assert_eq(RewardDraft.band_for(0), RewardDraft.Band.COMMON)
	assert_eq(RewardDraft.band_for(1), RewardDraft.Band.COMMON)
	assert_eq(RewardDraft.band_for(7), RewardDraft.Band.COMMON)
	assert_eq(RewardDraft.band_for(8), RewardDraft.Band.RARE)
	assert_eq(RewardDraft.band_for(15), RewardDraft.Band.RARE)
	assert_eq(RewardDraft.band_for(16), RewardDraft.Band.PERMANENT)
	assert_eq(RewardDraft.band_for(99), RewardDraft.Band.PERMANENT)


func test_low_banks_offer_three_different_common_gadgets():
	var cards := RewardDraft.offer(5, RunState.new(), GadgetDeck.new(1))
	assert_eq(cards.size(), 3)
	assert_eq(_kinds(cards), [RewardCard.Kind.GADGET, RewardCard.Kind.GADGET, RewardCard.Kind.GADGET])
	var ids := _ids(cards)
	for id in ids:
		assert_true(Gadgets.COMMON.has(id))
	assert_eq(ids.size(), 3)
	ids.sort()
	assert_ne(ids[0], ids[1])
	assert_ne(ids[1], ids[2])


func test_mid_banks_offer_rare_gadgets_or_suit_boosts():
	for seed_value in 12:
		var cards := RewardDraft.offer(10, RunState.new(), GadgetDeck.new(seed_value))
		assert_eq(cards.size(), 3)
		var seen := {}
		for card in cards:
			assert_false(seen.has(card.key()), "no duplicates")
			seen[card.key()] = true
			match card.kind:
				RewardCard.Kind.GADGET:
					assert_true(Gadgets.RARE.has(card.id))
				RewardCard.Kind.SUIT_O2, RewardCard.Kind.SUIT_BATTERY:
					pass
				_:
					fail_test("unexpected kind %d" % card.kind)


func test_high_banks_offer_card_upgrades_or_suit_modules():
	for seed_value in 12:
		var cards := RewardDraft.offer(20, RunState.new(), GadgetDeck.new(seed_value))
		assert_eq(cards.size(), 3)
		for card in cards:
			assert_true(card.kind in [RewardCard.Kind.UPGRADE, RewardCard.Kind.MODULE])


func test_high_banks_never_offer_what_the_run_already_has():
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER.slice(0, 4):
		run.card_levels[id] = 2
	run.modules.append(SuitModules.TITANIUM_FINS)
	for seed_value in 12:
		for card in RewardDraft.offer(20, run, GadgetDeck.new(seed_value)):
			if card.kind == RewardCard.Kind.UPGRADE:
				assert_eq(card.id, ConveyorState.ID_PROPELLERS)
			if card.kind == RewardCard.Kind.MODULE:
				assert_ne(card.id, SuitModules.TITANIUM_FINS)


func test_a_maxed_out_build_still_gets_three_cards_in_the_high_band():
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER:
		run.card_levels[id] = 2
	for id in SuitModules.ALL:
		run.modules.append(id)
	assert_eq(RewardDraft.offer(30, run, GadgetDeck.new(1)).size(), 3)


func test_offers_are_deterministic_for_a_seed():
	var a := RewardDraft.offer(10, RunState.new(), GadgetDeck.new(9))
	var b := RewardDraft.offer(10, RunState.new(), GadgetDeck.new(9))
	assert_eq(_ids(a), _ids(b))


# --- applying a pick ---------------------------------------------------------------

func test_suit_boosts_raise_max_oxygen_by_three_or_add_a_battery_slot():
	var run := RunState.new()
	assert_true(RewardDraft.apply(RewardCard.suit_o2(), run))
	assert_eq(run.max_o2(), 28)
	assert_true(RewardDraft.apply(RewardCard.suit_battery(), run))
	assert_eq(run.max_batteries(), 4)


func test_an_upgrade_takes_a_card_from_level_one_to_level_two_once():
	var run := RunState.new()
	assert_true(RewardDraft.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run))
	assert_eq(run.level_of(ConveyorState.ID_SONAR), 2)
	assert_false(RewardDraft.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run))
	assert_eq(run.upgraded_card_count(), 1)


func test_a_module_is_owned_once():
	var run := RunState.new()
	assert_true(RewardDraft.apply(RewardCard.module(SuitModules.CAPACITOR_HARNESS), run))
	assert_true(run.has_module(SuitModules.CAPACITOR_HARNESS))
	assert_false(RewardDraft.apply(RewardCard.module(SuitModules.CAPACITOR_HARNESS), run))
	assert_eq(run.modules.size(), 1)


func test_a_gadget_reward_becomes_a_keep_one_offer_so_a_full_hand_can_swap():
	var run := RunState.new()
	assert_true(RewardDraft.apply(RewardCard.gadget(Gadgets.REVERSE_GEAR), run))
	assert_eq(run.hand.current_offer(), [Gadgets.REVERSE_GEAR] as Array[String])
	assert_eq(run.hand.current_keep_count(), 1)
	assert_true(run.hand.choose([0] as Array[int]))
	assert_true(run.hand.has(Gadgets.REVERSE_GEAR))


func test_reward_cards_have_readable_labels():
	for card in [RewardCard.suit_o2(), RewardCard.suit_battery(), RewardCard.gadget(Gadgets.REVERSE_GEAR),
			RewardCard.upgrade(ConveyorState.ID_TOW), RewardCard.module(SuitModules.TITANIUM_FINS)]:
		assert_ne(card.label(), "")
