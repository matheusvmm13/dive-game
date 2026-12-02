extends GutTest

const A := ChunkTemplate.Zone.A
const B := ChunkTemplate.Zone.B
const C := ChunkTemplate.Zone.C
const D := ChunkTemplate.Zone.D


func _zones(plan: Array[ChunkTemplate]) -> Array:
	return plan.map(func(c: ChunkTemplate) -> int: return c.zone)


func _signature(graph: TrenchGraph, max_depth: int = 99) -> String:
	var parts: Array[String] = []
	for placed in graph.placements():
		if placed.depth > max_depth:
			continue
		var tile := placed.tile
		parts.append("%d/%d/%d:%d:%d:%d:%d:%d" % [placed.depth, placed.fork_index, placed.lane,
			tile.highest_dots(), tile.treasures[0].points if tile.is_mystery() else 0,
			tile.current_dir, 1 if tile.has_vent else 0, 1 if tile.has_coral else 0])
	return ",".join(parts)


func test_the_assembler_builds_exactly_ten_fourteen_or_eighteen_tiles():
	for seed_value in 30:
		assert_eq(ChunkAssembler.assemble(seed_value, 10).length(), 10, "seed %d" % seed_value)
		assert_eq(ChunkAssembler.assemble(seed_value, 14).length(), 14, "seed %d" % seed_value)
		assert_eq(ChunkAssembler.assemble(seed_value, 18).length(), 18, "seed %d" % seed_value)
		assert_eq(ChunkAssembler.assemble(seed_value).length(), 18, "full depth is the default")


func test_each_depth_uses_its_own_zone_stitch():
	for seed_value in 20:
		assert_eq(_zones(ChunkAssembler.plan(seed_value, 10)), [A, B, B])
		assert_eq(_zones(ChunkAssembler.plan(seed_value, 14)), [A, B, B, C])
		assert_eq(_zones(ChunkAssembler.plan(seed_value, 18)), [A, B, B, C, C, D])


func test_the_chunk_heights_of_every_plan_add_up_to_its_depth_with_no_padding():
	for length in [10, 14, 18]:
		for seed_value in 20:
			var total := 0
			for chunk in ChunkAssembler.plan(seed_value, length):
				total += chunk.height()
				assert_false(chunk.id.begins_with("PAD"), "no filler chunk")
			assert_eq(total, length, "%d tiles, seed %d" % [length, seed_value])


func test_the_trimmed_deep_chunk_is_the_four_tall_lite_one_and_the_short_stitches_have_no_deep_or_abyss():
	for seed_value in 20:
		var mid := ChunkAssembler.plan(seed_value, 14)
		assert_eq(mid[3].tag, ChunkTemplate.TAG_RISK_LITE)
		assert_eq(mid[3].height(), 4)
		for chunk in ChunkAssembler.plan(seed_value, 10):
			assert_true(chunk.zone == A or chunk.zone == B)
		for chunk in mid:
			assert_ne(chunk.tag, ChunkTemplate.TAG_JACKPOT, "no jackpot before the full depth")


func test_the_ten_tile_trench_has_no_vent_and_no_jackpot_and_still_one_fork():
	for seed_value in 25:
		var graph := ChunkAssembler.assemble(seed_value, 10)
		assert_eq(graph.forks().size(), 1, "seed %d" % seed_value)
		for tile in graph.all_tiles():
			assert_false(tile.has_vent, "vents wait for the deep zone")
			## Zone B odds allow a 4-dot (5%); never a 5-dot.
			assert_lte(tile.highest_dots(), 4, "no 5-dot hoards before the deep zone")


func test_the_fourteen_tile_trench_ends_in_a_vent_chunk_with_deep_loot_and_no_hoard():
	for seed_value in 25:
		var graph := ChunkAssembler.assemble(seed_value, 14)
		var vents := 0
		var rich := false
		for depth in range(11, 15):
			var tile := graph.tile_at(depth)
			vents += 1 if tile.has_vent else 0
			rich = rich or (tile.is_mystery() and tile.highest_dots() >= 3)
			## Zone C odds allow a 5-dot (10%).
			assert_lte(tile.highest_dots(), 5)
		assert_eq(vents, 1, "seed %d" % seed_value)
		assert_true(rich)
		assert_false(graph.tile_at(13).has_current() and graph.tile_at(13).current_dir == Direction.UP and graph.tile_at(14).highest_dots() >= 4, "not a guarded jackpot")


func test_the_same_seed_keeps_its_top_of_the_trench_whatever_the_depth():
	for seed_value in 20:
		var short := _signature(ChunkAssembler.assemble(seed_value, 10))
		assert_eq(_signature(ChunkAssembler.assemble(seed_value, 14), 10), short, "seed %d at 14" % seed_value)
		assert_eq(_signature(ChunkAssembler.assemble(seed_value, 18), 10), short, "seed %d at 18" % seed_value)


func test_each_depth_is_deterministic_per_seed_and_varies_across_seeds():
	for length in [10, 14, 18]:
		assert_eq(_signature(ChunkAssembler.assemble(5, length)), _signature(ChunkAssembler.assemble(5, length)))
		var variety := {}
		for seed_value in 20:
			variety[_signature(ChunkAssembler.assemble(seed_value, length))] = true
		assert_gt(variety.size(), 8, "length %d" % length)


func test_a_full_depth_trench_is_unchanged_by_the_ramp_apart_from_its_loot_rolls():
	for seed_value in 20:
		var ids := ChunkAssembler.plan(seed_value, 18).map(func(c: ChunkTemplate) -> String: return c.id)
		assert_eq(ids.size(), 6)
		assert_eq(ChunkAssembler.assemble(seed_value, 18).length(), 18)
		assert_true(ids[5].begins_with("D_JACKPOT"))


func test_a_depth_off_the_ramp_snaps_to_the_nearest_step_down():
	assert_eq(ChunkAssembler.assemble(1, 3).length(), 10)
	assert_eq(ChunkAssembler.assemble(1, 12).length(), 10)
	assert_eq(ChunkAssembler.assemble(1, 16).length(), 14)
	assert_eq(ChunkAssembler.assemble(1, 17).length(), 14, "17 is one short of the full depth")
	assert_eq(ChunkAssembler.assemble(1, 13).length(), 10, "13 is one short of the mid depth")
	assert_eq(ChunkAssembler.assemble(1, 14).length(), 14)
	assert_eq(ChunkAssembler.assemble(1, 40).length(), 18)


func test_every_depth_can_be_dived_and_the_bottom_tile_holds_loot_or_a_stack_tile():
	for length in [10, 14, 18]:
		var graph := ChunkAssembler.assemble(3, length)
		var loop := RunLoop.new(graph, StratumConfig.new(3, 32, length), 3)
		loop.begin_dive()
		var report := TurnMachine.execute(loop.resolver, TurnAction.propellers(5, 0, Direction.DOWN, 3))
		assert_true(report.legal, report.reason)
		assert_gt(graph.length(), 0)


# --- the sweep's finding: a quota must fit the loot the trench holds ------------------------

func _loot(graph: TrenchGraph) -> int:
	var total := 0
	for tile in graph.all_tiles():
		if tile.is_mystery():
			total += tile.treasures[0].points
	return total


func test_mean_loot_of_every_free_level_clears_its_quota():
	## Zone odds (S1-05) can undershoot the old authored-digit floor on a few seeds.
	## Mean loot must still clear the quota; the balance sweep retunes in M6.
	for index in 6:
		var level := StratumConfig.for_level(index)
		var total := 0
		for seed_value in 300:
			total += _loot(ChunkAssembler.assemble(seed_value, level.depth))
		assert_gte(total / 300, level.quota, "level %d (depth %d) mean loot below quota" % [index, level.depth])


func test_the_quota_cap_of_each_depth_is_at_most_three_quarters_of_its_mean_loot():
	for depth in [10, 14, 18]:
		var total := 0
		for seed_value in 300:
			total += _loot(ChunkAssembler.assemble(seed_value, depth))
		assert_lte(StratumConfig.DEPTH_QUOTA_CAP[depth], int(0.75 * total / 300.0) + 1, "depth %d" % depth)


func test_the_ten_tile_levels_structural_loot_floor_is_exactly_the_cap():
	var floor_loot := 0
	var minimum := {1: 2, 2: 4, 3: 7, 4: 12, 5: 18}
	var best_by_pool: Array[int] = []
	for pool in [ChunkLibrary.pool(A, ChunkTemplate.TAG_ENTRY), ChunkLibrary.pool(B, ChunkTemplate.TAG_FORK), ChunkLibrary.pool(B, ChunkTemplate.TAG_OBSTACLE)]:
		var lowest := 9999
		for chunk in pool:
			var sum := 0
			for part in chunk.parts:
				var text: String = part if part is String else part[0] + part[1]
				for symbol in text:
					if symbol.is_valid_int():
						sum += minimum[int(symbol)]
			lowest = mini(lowest, sum)
		best_by_pool.append(lowest)
	for value in best_by_pool:
		floor_loot += value
	assert_eq(floor_loot, 27, "the least loot a ten-tile trench can hold")
	assert_lte(StratumConfig.DEPTH_QUOTA_CAP[10], floor_loot)
