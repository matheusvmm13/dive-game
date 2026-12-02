extends GutTest

## Scrap trays: Commons for 1-2 dots, better for 3-5. No Suit Modules.


func _relic(dots: int, affinity: String = "") -> Treasure:
	var treasure := Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x)
	treasure.affinity = affinity if affinity != "" else Tools.SPARE_TANK
	return treasure


func _offer(dots: int, seed_value: int = 1, run: RunState = null, unlocked: Array[String] = Tools.ALL, taken: Array[RewardCard] = []) -> Array[RewardCard]:
	return ScrapTray.offer(_relic(dots), run if run != null else RunState.new(), ToolDeck.new(seed_value), unlocked, taken)


func _keys(cards: Array[RewardCard]) -> Array:
	return cards.map(func(card: RewardCard) -> String: return card.key())


func test_the_dot_level_picks_the_band():
	assert_false(ScrapTray.is_better(1))
	assert_false(ScrapTray.is_better(2))
	assert_true(ScrapTray.is_better(3))


func test_one_and_two_dot_relics_offer_three_different_common_gadgets():
	for dots in [1, 2]:
		for seed_value in 8:
			var cards := _offer(dots, seed_value)
			assert_eq(cards.size(), 3)
			for card in cards:
				assert_eq(card.kind, RewardCard.Kind.GADGET)
				assert_true(Tools.COMMON.has(card.id), card.id)
			var unique := {}
			for key in _keys(cards):
				unique[key] = true
			assert_eq(unique.size(), 3)


func test_a_melted_three_to_five_dot_relic_offers_three_better_options():
	for dots in [3, 4, 5]:
		for seed_value in 12:
			var cards := _offer(dots, seed_value)
			assert_eq(cards.size(), 3)
			var unique := {}
			for card in cards:
				unique[card.key()] = true
				assert_ne(card.kind, RewardCard.Kind.MODULE)
			assert_eq(unique.size(), 3)


func test_req_bench_005_high_tier_tray_has_no_modules():
	for seed_value in 40:
		for card in _offer(5, seed_value):
			assert_ne(card.kind, RewardCard.Kind.MODULE)


func test_a_better_tray_always_holds_a_lasting_upgrade_not_only_gadgets():
	for seed_value in 20:
		var lasting := _offer(4, seed_value).filter(func(card: RewardCard) -> bool: return card.kind != RewardCard.Kind.GADGET)
		assert_gte(lasting.size(), 1, "seed %d" % seed_value)


func test_level_two_flips_are_only_offered_for_cards_still_at_one():
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER.slice(0, 4):
		run.card_levels[id] = RunState.LEVEL_II
	for seed_value in 30:
		for card in _offer(5, seed_value, run):
			if card.kind == RewardCard.Kind.UPGRADE:
				assert_eq(card.id, ConveyorState.ID_PROPELLERS)


func test_options_already_picked_elsewhere_are_left_out():
	var taken: Array[RewardCard] = [RewardCard.upgrade(ConveyorState.ID_PROPELLERS), RewardCard.upgrade(ConveyorState.ID_TOW)]
	for seed_value in 30:
		for card in _offer(5, seed_value, null, Tools.ALL, taken):
			assert_false(card.key() in [taken[0].key(), taken[1].key()])


func test_a_nearly_maxed_run_still_gets_options():
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER:
		run.card_levels[id] = RunState.LEVEL_II
	for seed_value in 8:
		assert_gte(_offer(4, seed_value, run).size(), 2, "tool + two suit boosts")


func test_the_same_seed_offers_the_same_tray():
	assert_eq(_keys(_offer(4, 9)), _keys(_offer(4, 9)))


func test_applying_a_gadget_opens_a_keep_one_offer():
	var run := RunState.new()
	assert_true(ScrapTray.apply(RewardCard.tool(Tools.REVERSE_GEAR), run))
	assert_eq(run.hand.current_offer(), [Tools.REVERSE_GEAR] as Array[String])


func test_applying_suit_boosts_and_upgrades():
	var run := RunState.new()
	assert_true(ScrapTray.apply(RewardCard.suit_o2(), run))
	assert_eq(run.max_o2(), RunState.BASE_MAX_O2 + 3)
	assert_true(ScrapTray.apply(RewardCard.suit_power_cell(), run))
	assert_eq(run.max_power_cells(), ConveyorState.BASE_MAX_POWER_CELLS + 1)
	assert_true(ScrapTray.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run))
	assert_eq(run.level_of(ConveyorState.ID_SONAR), RunState.LEVEL_II)
	assert_false(ScrapTray.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run))


func test_lasting_options_are_the_ones_that_cannot_be_taken_twice():
	assert_true(ScrapTray.is_unique(RewardCard.upgrade(ConveyorState.ID_TOW)))
	assert_false(ScrapTray.is_unique(RewardCard.suit_o2()))
	assert_false(ScrapTray.is_unique(RewardCard.tool(Tools.REVERSE_GEAR)))


func test_req_bench_007_tray_draws_only_unlocked_tools():
	var unlocked: Array[String] = [Tools.SPARE_TANK, Tools.REVERSE_GEAR, Tools.EMERGENCY_OVERCLOCK]
	for seed_value in 40:
		for card in _offer(2, seed_value, null, unlocked):
			assert_true(unlocked.has(card.id), card.id)
		for card in _offer(4, seed_value, null, unlocked):
			if card.kind == RewardCard.Kind.GADGET:
				assert_true(unlocked.has(card.id), card.id)


func test_req_bench_008_tool_option_fallback_order():
	var relic := _relic(4, Tools.PING)
	## Affinity unlocked.
	var with_aff := ScrapTray.offer(relic, RunState.new(), ToolDeck.new(1), Tools.ALL)
	assert_eq(with_aff[0].id, Tools.PING)
	## Affinity locked, Rare unlocked.
	var rares_only: Array[String] = Tools.RARE.duplicate()
	var no_aff := ScrapTray.offer(relic, RunState.new(), ToolDeck.new(2), rares_only)
	assert_true(Tools.RARE.has(no_aff[0].id))
	## Only Commons unlocked.
	var commons_only: Array[String] = [Tools.SPARE_TANK, Tools.REVERSE_GEAR]
	var commons := ScrapTray.offer(relic, RunState.new(), ToolDeck.new(3), commons_only)
	assert_true(commons_only.has(commons[0].id))
	## Nothing unlocked: no tool option.
	var empty := ScrapTray.offer(relic, RunState.new(), ToolDeck.new(4), [] as Array[String])
	assert_true(empty.filter(func(c: RewardCard) -> bool: return c.kind == RewardCard.Kind.GADGET).is_empty())


func test_req_bench_009_short_tray_and_empty_tray():
	var one: Array[String] = [Tools.SPARE_TANK]
	assert_eq(_offer(1, 1, null, one).size(), 1)
	var run := RunState.new()
	for id in ConveyorState.DEFAULT_ORDER:
		run.card_levels[id] = RunState.LEVEL_II
	var high := ScrapTray.offer(_relic(4), run, ToolDeck.new(1), [] as Array[String])
	assert_eq(high.size(), 2, "two suit boosts, no tool, no Level II")
	assert_true(ScrapTray.offer(_relic(1), run, ToolDeck.new(1), [] as Array[String]).is_empty())
