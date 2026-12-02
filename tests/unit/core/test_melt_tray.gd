extends GutTest

## The three options a melted relic offers: Commons for 1-2 dots, better for 3-5.


func _ids(cards: Array[RewardCard]) -> Array:
	return cards.map(func(card: RewardCard) -> String: return card.id)


func _keys(cards: Array[RewardCard]) -> Array:
	return cards.map(func(card: RewardCard) -> String: return card.key())


func test_the_dot_level_picks_the_band():
	assert_false(MeltTray.is_better(1))
	assert_false(MeltTray.is_better(2))
	assert_true(MeltTray.is_better(3))
	assert_true(MeltTray.is_better(4))
	assert_true(MeltTray.is_better(5))


func test_one_and_two_dot_relics_offer_three_different_common_gadgets():
	for dots in [1, 2]:
		for seed_value in 8:
			var cards := MeltTray.offer(dots, RunState.new(), GadgetDeck.new(seed_value))
			assert_eq(cards.size(), 3)
			for card in cards:
				assert_eq(card.kind, RewardCard.Kind.GADGET)
				assert_true(Gadgets.COMMON.has(card.id), card.id)
			assert_eq(_keys(cards).size(), 3)
			var unique := {}
			for key in _keys(cards):
				unique[key] = true
			assert_eq(unique.size(), 3, "three distinct options")


func test_three_to_five_dot_relics_offer_three_better_options():
	for dots in [3, 4, 5]:
		for seed_value in 12:
			var cards := MeltTray.offer(dots, RunState.new(), GadgetDeck.new(seed_value))
			assert_eq(cards.size(), 3)
			var unique := {}
			for card in cards:
				unique[card.key()] = true
				if card.kind == RewardCard.Kind.GADGET:
					assert_true(Gadgets.RARE.has(card.id), "better gadgets are Rares: " + card.id)
			assert_eq(unique.size(), 3, "three distinct options")


func test_a_better_tray_always_holds_a_lasting_upgrade_not_only_gadgets():
	for seed_value in 20:
		var cards := MeltTray.offer(4, RunState.new(), GadgetDeck.new(seed_value))
		var lasting := cards.filter(func(card: RewardCard) -> bool: return card.kind != RewardCard.Kind.GADGET)
		assert_gte(lasting.size(), 1, "seed %d" % seed_value)


func test_a_better_tray_is_a_mix_across_many_seeds():
	var kinds := {}
	for seed_value in 60:
		for card in MeltTray.offer(5, RunState.new(), GadgetDeck.new(seed_value)):
			kinds[card.kind] = true
	for kind in [RewardCard.Kind.GADGET, RewardCard.Kind.SUIT_O2, RewardCard.Kind.UPGRADE]:
		assert_true(kinds.has(kind), "kind %d appears" % kind)


func test_level_two_flips_are_only_offered_for_cards_still_at_one():
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER.slice(0, 4):
		run.card_levels[id] = RunState.LEVEL_II
	for seed_value in 30:
		for card in MeltTray.offer(5, run, GadgetDeck.new(seed_value)):
			if card.kind == RewardCard.Kind.UPGRADE:
				assert_eq(card.id, ConveyorState.ID_PROPELLERS)


func test_modules_already_owned_are_not_offered():
	var run := RunState.new()
	run.modules.append(SuitModules.TITANIUM_FINS)
	for seed_value in 30:
		for card in MeltTray.offer(5, run, GadgetDeck.new(seed_value)):
			if card.kind == RewardCard.Kind.MODULE:
				assert_ne(card.id, SuitModules.TITANIUM_FINS)


func test_options_already_picked_elsewhere_are_left_out():
	var taken: Array[RewardCard] = [RewardCard.upgrade(ConveyorState.ID_PROPELLERS), RewardCard.upgrade(ConveyorState.ID_TOW)]
	for seed_value in 30:
		for card in MeltTray.offer(5, RunState.new(), GadgetDeck.new(seed_value), taken):
			assert_false(card.key() in [taken[0].key(), taken[1].key()])


func test_a_nearly_maxed_run_still_gets_three_options():
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER:
		run.card_levels[id] = RunState.LEVEL_II
	for module_id in SuitModules.ALL:
		run.modules.append(module_id)
	for seed_value in 8:
		assert_eq(MeltTray.offer(4, run, GadgetDeck.new(seed_value)).size(), 3)


func test_the_same_seed_offers_the_same_tray():
	var first := MeltTray.offer(4, RunState.new(), GadgetDeck.new(9))
	var second := MeltTray.offer(4, RunState.new(), GadgetDeck.new(9))
	assert_eq(_keys(first), _keys(second))


func test_applying_a_gadget_opens_a_keep_one_offer():
	var run := RunState.new()
	assert_true(MeltTray.apply(RewardCard.gadget(Gadgets.REVERSE_GEAR), run))
	assert_eq(run.hand.current_offer(), [Gadgets.REVERSE_GEAR] as Array[String])
	assert_eq(run.hand.current_keep_count(), 1)


func test_applying_suit_boosts_and_upgrades():
	var run := RunState.new()
	assert_true(MeltTray.apply(RewardCard.suit_o2(), run))
	assert_eq(run.max_o2(), RunState.BASE_MAX_O2 + 3)
	assert_true(MeltTray.apply(RewardCard.suit_power_cell(), run))
	assert_eq(run.max_power_cells(), ConveyorState.BASE_MAX_POWER_CELLS + 1)
	assert_true(MeltTray.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run))
	assert_eq(run.level_of(ConveyorState.ID_SONAR), RunState.LEVEL_II)
	assert_false(MeltTray.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run), "already II")
	assert_true(MeltTray.apply(RewardCard.module(SuitModules.SALVAGE_MAGNET), run))
	assert_true(run.has_module(SuitModules.SALVAGE_MAGNET))
	assert_false(MeltTray.apply(RewardCard.module(SuitModules.SALVAGE_MAGNET), run), "already owned")


func test_lasting_options_are_the_ones_that_cannot_be_taken_twice():
	assert_true(MeltTray.is_unique(RewardCard.upgrade(ConveyorState.ID_TOW)))
	assert_true(MeltTray.is_unique(RewardCard.module(SuitModules.TITANIUM_FINS)))
	assert_false(MeltTray.is_unique(RewardCard.suit_o2()))
	assert_false(MeltTray.is_unique(RewardCard.gadget(Gadgets.REVERSE_GEAR)))
