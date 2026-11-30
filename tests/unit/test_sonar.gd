extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")

const SONAR := ConveyorState.ID_SONAR


## Rows 1..rows; every depth in `loot_depths` holds a tier 1 treasure.
func _trench(rows: int, loot_depths: Array) -> TrenchGraph:
	var g := TrenchGraph.new()
	for d in range(1, rows + 1):
		g.add_row(TrenchTile.with_treasure(Treasure.of_tier(1, 3)) if loot_depths.has(d) else TrenchTile.plain())
	return g


func _revealed_depths(tr: TurnResolver, rows: int) -> Array:
	var depths := []
	for d in range(1, rows + 1):
		if tr.trench.tile_at(d, tr.lane_choices).revealed:
			depths.append(d)
	return depths


func _sonar_in_slot(tr: TurnResolver, slot: int) -> void:
	var others: Array[String] = []
	for id in ConveyorState.DEFAULT_ORDER:
		if id != SONAR:
			others.append(id)
	others.insert(slot - 1, SONAR)
	tr.conveyor.slots = others


func test_scan_counts_are_s_at_level_one_and_s_plus_two_at_level_two():
	for s in range(1, 8):
		assert_eq(ActionCards.sonar_scan_count(s, 1), s)
		assert_eq(ActionCards.sonar_scan_count(s, 2), s + 2)


func test_gadget_draws_match_the_gdd_table():
	# draw, keep per strength 1..7
	var level_one := {1: [0, 0], 2: [0, 0], 3: [1, 1], 4: [1, 1], 5: [2, 1], 6: [2, 2], 7: [2, 2]}
	var level_two := {1: [1, 1], 2: [1, 1], 3: [2, 1], 4: [2, 1], 5: [2, 2], 6: [3, 2], 7: [3, 2]}
	for s in range(1, 8):
		assert_eq(ActionCards.sonar_gadget_draw(s, 1), Vector2i(level_one[s][0], level_one[s][1]), "L1 S=%d" % s)
		assert_eq(ActionCards.sonar_gadget_draw(s, 2), Vector2i(level_two[s][0], level_two[s][1]), "L2 S=%d" % s)


func test_battery_bonus_and_nudge_thresholds():
	for level in [1, 2]:
		assert_eq(ActionCards.sonar_battery_bonus(4, level), 0)
		assert_eq(ActionCards.sonar_battery_bonus(5, level), 1)
	assert_false(ActionCards.sonar_nudge_available(3, 1))
	assert_false(ActionCards.sonar_nudge_available(2, 2))
	assert_true(ActionCards.sonar_nudge_available(3, 2))


func test_range_is_depth_plus_twice_strength_at_level_one_and_unlimited_at_level_two():
	assert_true(ActionCards.sonar_in_range(10, 2, 4, 1), "2 + 8 = 10")
	assert_false(ActionCards.sonar_in_range(11, 2, 4, 1))
	assert_true(ActionCards.sonar_in_range(24, 0, 1, 2))


func test_unrevealed_mystery_tiles_are_treasure_tiles_not_yet_scanned():
	assert_true(TrenchTile.with_treasure(Treasure.of_tier(1, 3)).is_unrevealed_mystery())
	assert_false(TrenchTile.plain().is_unrevealed_mystery())
	var seen := TrenchTile.with_treasure(Treasure.of_tier(1, 3))
	seen.revealed = true
	assert_false(seen.is_unrevealed_mystery())
	var stack := TrenchTile.ruin_stack([Treasure.of_tier(3, 13)] as Array[Treasure])
	assert_false(stack.is_unrevealed_mystery(), "ruin stacks are face-up")


func test_all_tiles_lists_both_fork_lanes_with_their_depth():
	var g := Factory.with_fork(2, Factory.tiles(2), Factory.tiles(2), 1)
	var depths := []
	for entry in g.all_tiles([]):
		depths.append(entry.depth)
	assert_eq(depths, [1, 2, 3, 3, 4, 4, 5])


func test_default_scan_reveals_the_nearest_unrevealed_tiles_below_the_player():
	var tr := Factory.resolver_on(_trench(12, [3, 5, 7, 9]), 2)
	_sonar_in_slot(tr, 2) # S=2 -> scan 2, range 2 + 4 = 6
	assert_true(tr.play_sonar(2, 0))
	assert_eq(_revealed_depths(tr, 12), [3, 5])
	assert_eq(tr.conveyor.slots[0], SONAR, "played card slides to slot 1")


func test_default_scan_skips_revealed_tiles_plain_tiles_and_tiles_above():
	var tr := Factory.resolver_on(_trench(12, [1, 3, 5, 7]), 2)
	tr.trench.tile_at(3, tr.lane_choices).revealed = true
	_sonar_in_slot(tr, 3) # S=3 -> scan 3, range 2 + 6 = 8
	assert_true(tr.play_sonar(3, 0))
	assert_eq(_revealed_depths(tr, 12), [3, 5, 7], "depth 1 is above the player and stays hidden")


func test_level_one_range_limits_the_default_scan():
	var tr := Factory.resolver_on(_trench(12, [3, 9]), 2)
	_sonar_in_slot(tr, 2) # S=2 -> scan 2, range 2 + 4 = 6: depth 9 is out of range
	assert_true(tr.play_sonar(2, 0))
	assert_eq(_revealed_depths(tr, 12), [3])


func test_scanning_with_nothing_to_reveal_is_still_a_legal_play():
	var tr := Factory.resolver_on(_trench(12, []), 2)
	assert_true(tr.play_sonar(4, 0))
	assert_eq(tr.conveyor.slots[0], SONAR)


func test_the_player_can_tap_select_targets_within_range():
	var tr := Factory.resolver_on(_trench(12, [3, 5, 9]), 2)
	var far := tr.trench.tile_at(9, tr.lane_choices)
	assert_true(tr.play_sonar(4, 0, [far] as Array[TrenchTile])) # S=4, range 10
	assert_eq(_revealed_depths(tr, 12), [9])


func test_tap_selection_rejects_out_of_range_overcount_duplicates_and_non_mystery_tiles():
	var tr := Factory.resolver_on(_trench(14, [3, 5, 12]), 2)
	_sonar_in_slot(tr, 1) # S=1 -> scan 1, range 4
	var near := tr.trench.tile_at(3, tr.lane_choices)
	var mid := tr.trench.tile_at(5, tr.lane_choices)
	var far := tr.trench.tile_at(12, tr.lane_choices)
	var plain := tr.trench.tile_at(4, tr.lane_choices)
	assert_false(tr.play_sonar(1, 0, [far] as Array[TrenchTile]), "out of range")
	assert_false(tr.play_sonar(1, 0, [near, mid] as Array[TrenchTile]), "S=1 scans one tile")
	assert_false(tr.play_sonar(1, 0, [plain] as Array[TrenchTile]), "nothing hidden there")
	_sonar_in_slot(tr, 3) # S=3 -> scan 3
	assert_false(tr.play_sonar(3, 0, [near, near] as Array[TrenchTile]), "duplicate")
	assert_eq(_revealed_depths(tr, 14), [], "illegal plays reveal nothing")
	assert_eq(tr.conveyor.slots[2], SONAR)


func test_level_two_scans_anywhere_in_the_trench():
	var tr := Factory.resolver_on(_trench(24, [20, 22, 23, 24]), 1)
	tr.run.card_levels[SONAR] = 2
	_sonar_in_slot(tr, 1) # S=1 -> scan 3, unlimited range
	assert_true(tr.play_sonar(1, 0))
	assert_eq(_revealed_depths(tr, 24), [20, 22, 23])


func test_sonar_reaches_tiles_in_the_other_fork_lane():
	var right: Array[TrenchTile] = [TrenchTile.with_treasure(Treasure.of_tier(3, 13)), TrenchTile.plain()]
	var g := Factory.with_fork(1, Factory.tiles(2), right, 1)
	var tr := Factory.resolver_on(g, 0)
	assert_true(tr.play_sonar(4, 0)) # chose left lane, but the risky lane's loot is scanned
	assert_true(right[0].revealed)


func test_revealed_tiles_stay_revealed_across_dives():
	var tr := Factory.resolver_on(_trench(6, [3]), 0)
	assert_true(tr.play_sonar(4, 0))
	tr.start_dive()
	assert_true(tr.trench.tile_at(3, tr.lane_choices).revealed)


func test_tiles_revealed_signal_reports_what_was_scanned():
	var tr := Factory.resolver_on(_trench(12, [3, 5]), 2)
	var seen: Array[TrenchTile] = []
	tr.tiles_revealed.connect(func(tiles): seen.assign(tiles))
	assert_true(tr.play_sonar(4, 0))
	assert_eq(seen.size(), 2)
	assert_same(seen[0], tr.trench.tile_at(3, tr.lane_choices))


func test_gadget_draw_signal_fires_with_the_gdd_draw_and_keep_counts():
	var tr := Factory.resolver_on(_trench(6, []), 2)
	var draws := []
	tr.gadgets_drawn.connect(func(draw_count, keep_count): draws.append([draw_count, keep_count]))
	assert_true(tr.play_sonar(4, 0)) # S=4 L1 -> draw 1 keep 1
	assert_eq(draws, [[1, 1]])
	_sonar_in_slot(tr, 5)
	tr.conveyor.batteries = 2
	assert_true(tr.play_sonar(5, 2)) # S=7 L1 -> draw 2 keep 2
	assert_eq(draws, [[1, 1], [2, 2]])


func test_no_gadget_draw_signal_when_the_table_gives_none():
	var tr := Factory.resolver_on(_trench(6, []), 2)
	_sonar_in_slot(tr, 2) # S=2 L1 -> nothing
	var draws := []
	tr.gadgets_drawn.connect(func(draw_count, keep_count): draws.append([draw_count, keep_count]))
	assert_true(tr.play_sonar(2, 0))
	assert_eq(draws, [])


func test_strength_five_or_more_earns_a_battery():
	var tr := Factory.resolver_on(_trench(6, []), 2)
	_sonar_in_slot(tr, 5)
	assert_true(tr.play_sonar(5, 0))
	assert_eq(tr.conveyor.batteries, 1)


func test_conveyor_nudge_swaps_two_adjacent_cards_after_the_shift():
	var tr := Factory.resolver_on(_trench(6, []), 2)
	tr.run.card_levels[SONAR] = 2
	assert_true(tr.play_sonar(4, 0, [] as Array[TrenchTile], 2)) # S=4
	assert_eq(tr.conveyor.slot_names(), [
		SONAR, ConveyorState.ID_REBREATHER, ConveyorState.ID_TOW,
		ConveyorState.ID_SALVAGE, ConveyorState.ID_PROPELLERS,
	])


func test_nudge_needs_level_two_strength_three_and_a_valid_slot():
	var level_one := Factory.resolver_on(_trench(6, []), 2)
	assert_false(level_one.play_sonar(4, 0, [] as Array[TrenchTile], 2), "level I has no nudge")
	var low := Factory.resolver_on(_trench(6, []), 2)
	low.run.card_levels[SONAR] = 2
	_sonar_in_slot(low, 2) # S=2
	assert_false(low.play_sonar(2, 0, [] as Array[TrenchTile], 2), "needs S >= 3")
	var bad := Factory.resolver_on(_trench(6, []), 2)
	bad.run.card_levels[SONAR] = 2
	assert_false(bad.play_sonar(4, 0, [] as Array[TrenchTile], 5), "slot 5 has no neighbour")
	assert_false(bad.play_sonar(4, 0, [] as Array[TrenchTile], -1))
	assert_eq(bad.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)


func test_illegal_sonar_plays_change_nothing():
	var tr := Factory.resolver_on(_trench(6, [3]), 2)
	tr.conveyor.batteries = 1
	assert_false(tr.play_sonar(3, 0), "slot 3 holds Salvage")
	assert_false(tr.play_sonar(4, 2), "only 1 battery held")
	assert_eq(_revealed_depths(tr, 6), [])
	assert_eq(tr.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER)
