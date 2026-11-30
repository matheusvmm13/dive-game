extends GutTest

const SYMBOLS_HAZARD := "cv<>"


func _symbols(chunk: ChunkTemplate) -> String:
	var all := ""
	for part in chunk.parts:
		if part is String:
			all += part
		else:
			all += part[0] + part[1]
	return all


func _dots(chunk: ChunkTemplate) -> Array[int]:
	var found: Array[int] = []
	for symbol in _symbols(chunk):
		if symbol.is_valid_int():
			found.append(int(symbol))
	return found


func _has_hazard(chunk: ChunkTemplate) -> bool:
	for symbol in _symbols(chunk):
		if SYMBOLS_HAZARD.contains(symbol):
			return true
	return false


func test_the_pool_has_twelve_hand_authored_chunks():
	assert_eq(ChunkLibrary.all().size(), 12)


func test_every_chunk_is_valid_and_has_a_unique_id_and_a_title():
	var seen := {}
	for chunk in ChunkLibrary.all():
		assert_true(chunk.is_valid(), chunk.id)
		assert_ne(chunk.title, "", chunk.id)
		assert_false(seen.has(chunk.id), "duplicate %s" % chunk.id)
		seen[chunk.id] = true
		assert_eq(ChunkLibrary.by_id(chunk.id), chunk)
	assert_null(ChunkLibrary.by_id("NOPE"))


func test_each_zone_has_chunks_of_exactly_its_picked_height():
	for chunk in ChunkLibrary.all():
		assert_eq(chunk.height(), ChunkAssembler.height_for(chunk.zone, chunk.tag), chunk.id)


func test_the_pools_the_assembler_draws_from_are_deep_enough():
	assert_gte(ChunkLibrary.pool(ChunkTemplate.Zone.A, ChunkTemplate.TAG_ENTRY).size(), 2)
	assert_gte(ChunkLibrary.pool(ChunkTemplate.Zone.B, ChunkTemplate.TAG_FORK).size(), 2)
	assert_gte(ChunkLibrary.pool(ChunkTemplate.Zone.B, ChunkTemplate.TAG_OBSTACLE).size(), 2)
	assert_gte(ChunkLibrary.pool(ChunkTemplate.Zone.C, ChunkTemplate.TAG_RISK).size(), 2)
	assert_gte(ChunkLibrary.pool(ChunkTemplate.Zone.D, ChunkTemplate.TAG_JACKPOT).size(), 1)


func test_the_shallows_are_gentle_one_and_two_dot_loot_and_no_hazards():
	for chunk in ChunkLibrary.pool(ChunkTemplate.Zone.A, ChunkTemplate.TAG_ENTRY):
		assert_false(_has_hazard(chunk), chunk.id)
		assert_false(chunk.is_fork(), chunk.id)
		assert_gt(_dots(chunk).size(), 0, chunk.id)
		for dots in _dots(chunk):
			assert_lte(dots, 2, chunk.id)


func test_fork_chunks_are_the_only_ones_with_lanes_and_they_live_in_the_mid_trench():
	for chunk in ChunkLibrary.all():
		assert_eq(chunk.is_fork(), chunk.tag == ChunkTemplate.TAG_FORK, chunk.id)
		if chunk.is_fork():
			assert_eq(chunk.zone, ChunkTemplate.Zone.B, chunk.id)


func test_fork_chunks_offer_a_safe_lane_and_a_relic_lane():
	for chunk in ChunkLibrary.pool(ChunkTemplate.Zone.B, ChunkTemplate.TAG_FORK):
		var lanes: Array = chunk.parts.filter(func(p): return p is Array)[0]
		assert_lt(lanes[0].count("c") + lanes[0].count("v"), lanes[1].length(), chunk.id)
		var safe_dots := 0
		var relic_dots := 0
		for symbol in lanes[0]:
			if symbol.is_valid_int():
				safe_dots += 1
		for symbol in lanes[1]:
			if symbol.is_valid_int():
				relic_dots += 1
		assert_gt(relic_dots, safe_dots, "%s: the relic lane carries more relics" % chunk.id)


func test_obstacle_chunks_mix_coral_or_a_current_with_two_or_three_dot_loot():
	for chunk in ChunkLibrary.pool(ChunkTemplate.Zone.B, ChunkTemplate.TAG_OBSTACLE):
		assert_true(_has_hazard(chunk), chunk.id)
		var rich := _dots(chunk).filter(func(d: int) -> bool: return d >= 2 and d <= 3)
		assert_gt(rich.size(), 0, chunk.id)


func test_high_risk_chunks_pair_a_vent_with_three_or_four_dot_loot():
	for chunk in ChunkLibrary.pool(ChunkTemplate.Zone.C, ChunkTemplate.TAG_RISK):
		assert_true(_symbols(chunk).contains("v"), chunk.id)
		var rich := _dots(chunk).filter(func(d: int) -> bool: return d >= 3 and d <= 4)
		assert_gt(rich.size(), 0, chunk.id)
		assert_false(chunk.is_fork(), chunk.id)


func test_the_jackpot_is_a_four_or_five_dot_tile_guarded_by_a_current_above_it():
	for chunk in ChunkLibrary.pool(ChunkTemplate.Zone.D, ChunkTemplate.TAG_JACKPOT):
		var symbols := _symbols(chunk)
		var last := int(symbols[symbols.length() - 1])
		assert_between(last, 4, 5, chunk.id)
		assert_true("<>".contains(symbols[symbols.length() - 2]), "%s: a current guards the hoard" % chunk.id)


func test_no_chunk_uses_anything_the_locked_rules_do_not_have():
	for chunk in ChunkLibrary.all():
		for symbol in _symbols(chunk):
			assert_true(ChunkTemplate.is_symbol(symbol), "%s uses %s" % [chunk.id, symbol])


func test_the_trimmed_deep_chunks_are_four_tall_with_a_vent_and_three_or_four_dot_loot():
	var lite := ChunkLibrary.pool(ChunkTemplate.Zone.C, ChunkTemplate.TAG_RISK_LITE)
	assert_gte(lite.size(), 2)
	for chunk in lite:
		assert_eq(chunk.height(), 4, chunk.id)
		assert_true(_symbols(chunk).contains("v"), chunk.id)
		assert_false(chunk.is_fork(), chunk.id)
		var rich := _dots(chunk).filter(func(d: int) -> bool: return d >= 3 and d <= 4)
		assert_gt(rich.size(), 0, chunk.id)
		for dots in _dots(chunk):
			assert_lte(dots, 4, "%s has no 5-dot hoard: that stays on the abyss floor" % chunk.id)


func test_the_full_deep_pool_is_untouched_by_the_trimmed_chunks():
	assert_eq(ChunkLibrary.pool(ChunkTemplate.Zone.C, ChunkTemplate.TAG_RISK).size(), 2)
	assert_eq(ChunkLibrary.pool(ChunkTemplate.Zone.D, ChunkTemplate.TAG_JACKPOT).size(), 2)
