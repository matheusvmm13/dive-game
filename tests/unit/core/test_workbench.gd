extends GutTest

## The Salvage Press: every relic from a surfaced backpack is banked or melted.


func _relics(dots_list: Array) -> Array[Treasure]:
	var relics: Array[Treasure] = []
	for dots in dots_list:
		relics.append(Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x))
	return relics


func _bench(dots_list: Array, run: RunState = null, seed_value: int = 1) -> SortingBench:
	var state := run if run != null else RunState.new()
	return SortingBench.new(_relics(dots_list), state, ToolDeck.new(seed_value))


func test_an_empty_backpack_is_already_complete_and_banks_nothing():
	var bench := _bench([])
	assert_true(bench.is_complete())
	assert_eq(bench.banked_points(), 0)
	assert_true(bench.confirm())


func test_every_relic_starts_undecided_and_blocks_confirm():
	var bench := _bench([2, 4])
	assert_eq(bench.relic_count(), 2)
	assert_eq(bench.choice_of(0), SortingBench.Choice.UNDECIDED)
	assert_false(bench.is_complete())
	assert_false(bench.confirm())


func test_banking_every_relic_adds_all_its_points_to_the_run():
	var run := RunState.new()
	var bench := _bench([1, 3, 5], run)
	for i in 3:
		assert_true(bench.bank(i))
	assert_true(bench.is_complete())
	assert_eq(bench.banked_points(), 2 + 7 + 18)
	assert_true(bench.confirm())
	assert_eq(run.archive_points, 27)


func test_melting_every_relic_banks_no_points_but_needs_a_pick_each():
	var run := RunState.new()
	var bench := _bench([2, 4], run)
	assert_true(bench.melt(0))
	assert_true(bench.melt(1))
	assert_false(bench.is_complete(), "a melt is only done once an option is picked")
	assert_true(bench.pick(0, 0))
	assert_true(bench.pick(1, 2))
	assert_true(bench.is_complete())
	assert_eq(bench.banked_points(), 0)
	assert_true(bench.confirm())
	assert_eq(run.archive_points, 0)


func test_a_mixed_bench_banks_only_the_banked_relics():
	var run := RunState.new()
	run.archive_points = 5
	var bench := _bench([3, 2, 5], run)
	bench.bank(0)
	bench.melt(1)
	bench.pick(1, 1)
	bench.bank(2)
	assert_eq(bench.banked_points(), 7 + 18)
	assert_eq(bench.projected_points(), 5 + 25)
	assert_eq(bench.bank_count(), 2)
	assert_eq(bench.melt_count(), 1)
	assert_true(bench.confirm())
	assert_eq(run.archive_points, 30)


func test_a_melted_one_or_two_dot_relic_offers_three_commons():
	for dots in [1, 2]:
		var bench := _bench([dots])
		bench.melt(0)
		var tray := bench.tray(0)
		assert_eq(tray.size(), 3)
		assert_false(bench.is_better_tray(0))
		for card in tray:
			assert_true(Tools.COMMON.has(card.id))


func test_a_melted_three_to_five_dot_relic_offers_three_better_options():
	for dots in [3, 4, 5]:
		var bench := _bench([dots])
		bench.melt(0)
		assert_eq(bench.tray(0).size(), 3)
		assert_true(bench.is_better_tray(0))


func test_only_a_melted_relic_has_a_tray():
	var bench := _bench([3])
	assert_eq(bench.tray(0).size(), 0)
	bench.bank(0)
	assert_eq(bench.tray(0).size(), 0)


func test_the_tray_is_stable_when_a_relic_is_re_melted():
	var bench := _bench([4])
	bench.melt(0)
	var first := bench.tray(0).map(func(card: RewardCard) -> String: return card.key())
	bench.bank(0)
	bench.melt(0)
	assert_eq(bench.tray(0).map(func(card: RewardCard) -> String: return card.key()), first)


func test_picks_outside_the_tray_or_on_an_unmelted_relic_are_refused():
	var bench := _bench([2, 2])
	assert_false(bench.pick(0, 0), "not melting yet")
	bench.melt(0)
	assert_false(bench.pick(0, 3))
	assert_false(bench.pick(0, -1))
	assert_false(bench.pick(5, 0))
	assert_false(bench.melt(7))
	assert_false(bench.bank(-1))


func test_switching_a_melted_relic_to_bank_drops_its_pick():
	var bench := _bench([3])
	bench.melt(0)
	bench.pick(0, 0)
	assert_not_null(bench.picked(0))
	bench.bank(0)
	assert_null(bench.picked(0))
	assert_eq(bench.banked_points(), 7)


func test_re_melting_clears_the_old_pick():
	var bench := _bench([3])
	bench.melt(0)
	bench.pick(0, 1)
	bench.melt(0)
	assert_null(bench.picked(0))
	assert_false(bench.is_complete())


func test_the_same_lasting_option_cannot_be_picked_for_two_relics():
	var run := RunState.new()
	for seed_value in 40:
		var bench := SortingBench.new(_relics([5, 5]), run, ToolDeck.new(seed_value))
		bench.melt(0)
		bench.melt(1)
		var keys := {}
		for relic in 2:
			for option in 3:
				var card := bench.tray(relic)[option]
				if ScrapTray.is_unique(card) and keys.has(card.key()):
					assert_false(bench.pick(relic, option), "duplicate lasting pick refused")
				else:
					assert_true(bench.pick(relic, option))
					if ScrapTray.is_unique(card):
						keys[card.key()] = true
					break


func test_confirm_applies_the_picks_and_only_once():
	var run := RunState.new()
	var bench := _bench([5], run)
	bench.melt(0)
	var choice := bench.tray(0)[0]
	assert_true(bench.pick(0, 0))
	assert_true(bench.confirm())
	assert_true(bench.confirmed)
	assert_false(bench.confirm(), "second confirm does nothing")
	match choice.kind:
		RewardCard.Kind.GADGET:
			assert_true(run.hand.has_pending_offer())
		RewardCard.Kind.SUIT_O2:
			assert_eq(run.max_o2_bonus, 3)
		RewardCard.Kind.SUIT_POWER_CELL:
			assert_eq(run.power_cell_slot_bonus, 1)
		RewardCard.Kind.UPGRADE:
			assert_eq(run.level_of(choice.id), RunState.LEVEL_II)
		_:
			fail_test("unexpected tray kind %d" % choice.kind)


func test_a_confirmed_bench_takes_no_more_changes():
	var bench := _bench([2])
	bench.bank(0)
	bench.confirm()
	assert_false(bench.melt(0))
	assert_false(bench.bank(0))


func test_each_melted_gadget_becomes_its_own_pending_offer():
	var run := RunState.new()
	var bench := _bench([1, 2], run)
	bench.melt(0)
	bench.melt(1)
	bench.pick(0, 0)
	bench.pick(1, 1)
	bench.confirm()
	assert_eq(run.hand.pending_offer_count(), 2)


func test_the_same_seed_gives_the_same_trays():
	var first := _bench([4, 2], null, 5)
	var second := _bench([4, 2], null, 5)
	for bench in [first, second]:
		bench.melt(0)
		bench.melt(1)
	for i in 2:
		assert_eq(first.tray(i).map(func(card: RewardCard) -> String: return card.key()), second.tray(i).map(func(card: RewardCard) -> String: return card.key()))


func test_the_bench_copies_the_relics_it_is_given():
	var relics := _relics([2])
	var bench := SortingBench.new(relics, RunState.new(), ToolDeck.new(1))
	relics.clear()
	assert_eq(bench.relic_count(), 1)


func test_req_bench_002_lost_loot_one_row_per_relic():
	## One free relic plus a Lost Loot of two stacked relics → three bench rows.
	var haul: Array[Treasure] = [Treasure.of_dots(1, 2)]
	for dots in [2, 3]:
		var stacked := Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x)
		stacked.stacked = true
		haul.append(stacked)
	var bench := SortingBench.new(haul, RunState.new(), ToolDeck.new(1))
	assert_eq(bench.relic_count(), 3)


func test_req_bench_004_low_tier_tray_uses_unlocked_commons():
	var unlocked: Array[String] = [Tools.SPARE_TANK, Tools.REVERSE_GEAR, Tools.EMERGENCY_OVERCLOCK]
	var relic := Treasure.of_dots(2, 4)
	relic.affinity = Tools.SPARE_TANK
	var tray := ScrapTray.offer(relic, RunState.new(), ToolDeck.new(1), unlocked)
	assert_eq(tray.size(), 3)
	assert_eq(tray[0].id, Tools.SPARE_TANK)
	for card in tray:
		assert_true(unlocked.has(card.id), card.id)


func test_req_bench_006_only_level_two_pick_is_unique():
	assert_true(ScrapTray.is_unique(RewardCard.upgrade(ConveyorState.ID_SONAR)))
	assert_false(ScrapTray.is_unique(RewardCard.suit_o2()))
	assert_false(ScrapTray.is_unique(RewardCard.suit_power_cell()))
	assert_false(ScrapTray.is_unique(RewardCard.tool(Tools.SPARE_TANK)))
	var run := RunState.new()
	var bench := SortingBench.new(_relics([5, 5]), run, ToolDeck.new(7))
	bench.melt(0)
	bench.melt(1)
	## Suit boosts may be picked on both rows; a Level II pick may not.
	var o2_a := -1
	var o2_b := -1
	var up_a := -1
	var up_b := -1
	for i in bench.tray(0).size():
		if bench.tray(0)[i].kind == RewardCard.Kind.SUIT_O2:
			o2_a = i
		if bench.tray(0)[i].kind == RewardCard.Kind.UPGRADE:
			up_a = i
	for i in bench.tray(1).size():
		if bench.tray(1)[i].kind == RewardCard.Kind.SUIT_O2:
			o2_b = i
		if bench.tray(1)[i].kind == RewardCard.Kind.UPGRADE and up_a >= 0 and bench.tray(1)[i].id == bench.tray(0)[up_a].id:
			up_b = i
	if o2_a >= 0 and o2_b >= 0:
		assert_true(bench.pick(0, o2_a))
		assert_true(bench.pick(1, o2_b), "boosts may repeat")
		bench.melt(0)
		bench.melt(1)
	if up_a >= 0 and up_b >= 0:
		assert_true(bench.pick(0, up_a))
		assert_false(bench.pick(1, up_b), "Level II pick is unique")
