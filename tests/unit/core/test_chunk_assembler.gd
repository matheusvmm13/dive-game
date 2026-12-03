extends GutTest

const A := ChunkTemplate.Zone.A
const B := ChunkTemplate.Zone.B
const C := ChunkTemplate.Zone.C
const D := ChunkTemplate.Zone.D


func _signature(graph: TrenchGraph) -> String:
	var parts: Array[String] = []
	for placed in graph.placements():
		var tile := placed.tile
		parts.append("%d/%d/%d:%d:%d:%d:%d:%d" % [placed.depth, placed.fork_index, placed.lane,
			tile.highest_dots(), tile.treasures[0].points if tile.is_mystery() else 0,
			tile.current_dir, 1 if tile.has_vent else 0, 1 if tile.has_coral else 0])
	return ",".join(parts)


func _ids(plan: Array[ChunkTemplate]) -> Array:
	return plan.map(func(c: ChunkTemplate) -> String: return c.id)


func test_the_four_zones_add_up_to_an_eighteen_tile_trench():
	assert_eq(ChunkAssembler.ZONE_LENGTHS, {A: 4, B: 6, C: 6, D: 2})
	assert_eq(ChunkAssembler.LENGTH, 18)
	assert_eq(ChunkAssembler.assemble(1).length(), 18)


func test_the_plan_has_one_entry_a_fork_and_an_obstacle_two_risks_and_a_jackpot():
	for seed_value in 25:
		var plan := ChunkAssembler.plan(seed_value)
		assert_eq(plan.size(), 6)
		var zones := plan.map(func(c: ChunkTemplate) -> int: return c.zone)
		assert_eq(zones, [A, B, B, C, C, D], "seed %d" % seed_value)
		assert_eq(plan[0].tag, ChunkTemplate.TAG_ENTRY)
		var tags := [plan[1].tag, plan[2].tag]
		tags.sort()
		assert_eq(tags, [ChunkTemplate.TAG_FORK, ChunkTemplate.TAG_OBSTACLE], "one fork pair and one obstacle in the mid-trench")
		assert_eq(plan[3].tag, ChunkTemplate.TAG_RISK)
		assert_eq(plan[4].tag, ChunkTemplate.TAG_RISK)
		assert_eq(plan[5].tag, ChunkTemplate.TAG_JACKPOT)


func test_the_fork_comes_first_in_some_levels_and_second_in_others():
	var orders := {}
	for seed_value in 40:
		orders[ChunkAssembler.plan(seed_value)[1].tag] = true
	assert_eq(orders.size(), 2)


func test_an_exhausted_pool_still_yields_a_chunk_rather_than_failing():
	var only := ChunkLibrary.pool(D, ChunkTemplate.TAG_JACKPOT)[0]
	var already: Array[ChunkTemplate] = [only, ChunkLibrary.pool(D, ChunkTemplate.TAG_JACKPOT)[1]]
	assert_not_null(ChunkAssembler._pick(RandomNumberGenerator.new(), D, ChunkTemplate.TAG_JACKPOT, already))


func test_every_zone_is_filled_to_exactly_its_depths():
	for seed_value in 25:
		var height := {A: 0, B: 0, C: 0, D: 0}
		for chunk in ChunkAssembler.plan(seed_value):
			height[chunk.zone] += chunk.height()
		assert_eq(height, ChunkAssembler.ZONE_LENGTHS, "seed %d" % seed_value)


func test_zones_map_to_the_depths_in_the_design():
	assert_eq(ChunkAssembler.zone_of_depth(1), A)
	assert_eq(ChunkAssembler.zone_of_depth(4), A)
	assert_eq(ChunkAssembler.zone_of_depth(5), B)
	assert_eq(ChunkAssembler.zone_of_depth(10), B)
	assert_eq(ChunkAssembler.zone_of_depth(11), C)
	assert_eq(ChunkAssembler.zone_of_depth(16), C)
	assert_eq(ChunkAssembler.zone_of_depth(17), D)
	assert_eq(ChunkAssembler.zone_of_depth(18), D)


func test_the_same_seed_builds_the_identical_trench_loot_included():
	assert_eq(_signature(ChunkAssembler.assemble(42)), _signature(ChunkAssembler.assemble(42)))
	assert_eq(_ids(ChunkAssembler.plan(42)), _ids(ChunkAssembler.plan(42)))


func test_different_seeds_pick_different_chunks_and_roll_different_loot():
	var signatures := {}
	var plans := {}
	for seed_value in 20:
		signatures[_signature(ChunkAssembler.assemble(seed_value))] = true
		plans[",".join(_ids(ChunkAssembler.plan(seed_value)))] = true
	assert_gt(signatures.size(), 12)
	assert_gt(plans.size(), 4)


func test_the_same_chunk_never_sits_next_to_itself():
	for seed_value in 60:
		var ids := _ids(ChunkAssembler.plan(seed_value))
		for i in ids.size() - 1:
			assert_ne(ids[i], ids[i + 1], "seed %d" % seed_value)


func test_the_two_high_risk_chunks_are_different_ones():
	for seed_value in 60:
		var plan := ChunkAssembler.plan(seed_value)
		assert_ne(plan[3].id, plan[4].id)


func test_the_shallows_hold_no_hazard_and_the_abyss_floor_ends_on_a_guarded_jackpot():
	for seed_value in 20:
		var graph := ChunkAssembler.assemble(seed_value)
		for depth in range(1, 5):
			var tile := graph.tile_at(depth)
			assert_false(tile.has_coral or tile.has_vent or tile.has_current(), "seed %d depth %d" % [seed_value, depth])
		var bottom := graph.tile_at(18)
		assert_true(bottom.is_mystery())
		assert_between(bottom.highest_dots(), 3, 5, "zone D odds: 3/4/5-dot")
		assert_true(graph.tile_at(17).has_current(), "a current guards the hoard")
		assert_eq(graph.tile_at(17).current_dir, Direction.UP)


func test_deep_zone_chunks_carry_vents():
	for seed_value in 20:
		var graph := ChunkAssembler.assemble(seed_value)
		var vents := 0
		for depth in range(11, 17):
			if graph.tile_at(depth).has_vent:
				vents += 1
		assert_gte(vents, 2, "two high-risk chunks, a vent each")


func test_a_fork_appears_in_the_mid_trench_with_equal_lanes_that_merge_back():
	for seed_value in 25:
		var graph := ChunkAssembler.assemble(seed_value)
		var forks := graph.forks()
		assert_eq(forks.size(), 1, "seed %d" % seed_value)
		var fork := forks[0]
		assert_between(fork.start, 5, 8)
		assert_eq(fork.lane_length(0), fork.lane_length(1))
		assert_eq(graph.row_of(18), 18, "equal lanes leave no gap")
		graph.choose_lane(0, 1)
		assert_eq(graph.length(), 18, "either lane reaches the same bottom")


func test_both_lanes_of_the_generated_fork_can_be_dived():
	for lane in [0, 1]:
		var graph := ChunkAssembler.assemble(7)
		var start := graph.forks()[0].start
		var dive := TurnResolver.new()
		dive.set_trench(graph)
		dive.start_dive()
		dive.begin_turn()
		dive.depth = start - 1
		var report := TurnMachine.execute(dive, TurnAction.propellers(5, 0, Direction.DOWN, 1).choosing_lane(0, lane))
		assert_true(report.legal, report.reason)
		assert_eq(graph.forks()[0].chosen, lane)


func test_mystery_points_are_rolled_inside_their_tier_for_every_seed():
	var seen_above_minimum := false
	for seed_value in 50:
		var graph := ChunkAssembler.assemble(seed_value)
		for tile in graph.all_tiles():
			if tile.is_mystery():
				var range_: Vector2i = Treasure.POINT_RANGES[tile.highest_dots()]
				assert_between(tile.treasures[0].points, range_.x, range_.y)
				if tile.treasures[0].points > range_.x:
					seen_above_minimum = true
				assert_false(tile.revealed, "face-down until Sonar")
	assert_true(seen_above_minimum, "loot is rolled, not pinned to the minimum")


func test_only_locked_tile_kinds_appear_and_generated_currents_push_one():
	for seed_value in 20:
		for tile in ChunkAssembler.assemble(seed_value).all_tiles():
			assert_true(tile.is_mystery() or tile.is_empty_sand() or tile.has_coral or tile.has_vent or tile.has_current())
			assert_false(tile.is_lost_loot)
			assert_false(tile.has_cable_snag)
			assert_false(tile.has_toxic_pocket)


func test_a_whole_generated_level_can_be_played_end_to_end():
	var loop := RunLoop.new(ChunkAssembler.assemble(3), StratumConfig.for_level(0), 3)
	loop.begin_dive()
	var report := TurnMachine.execute(loop.resolver, TurnAction.propellers(5, 0, Direction.DOWN, 4))
	assert_true(report.legal, report.detail)
	loop.resolver.extracted = true
	loop.end_dive()
	assert_gt(loop.trench.length(), 0)
	assert_lt(loop.trench.length(), 18, "collapse removed the emptied sand")


func test_req_tile_002_tier_rolls_follow_zone_odds():
	var a := ChunkAssembler.assemble(7)
	var b := ChunkAssembler.assemble(7)
	var tiers_a: Array[int] = []
	var tiers_b: Array[int] = []
	for depth in range(1, a.length() + 1):
		var tile_a := a.tile_at(depth)
		var tile_b := b.tile_at(depth)
		if tile_a != null and tile_a.is_mystery():
			tiers_a.append(tile_a.highest_dots())
			tiers_b.append(tile_b.highest_dots())
	assert_eq(tiers_a, tiers_b, "same seed, same tiers")
	for zone in [ChunkTemplate.Zone.A, ChunkTemplate.Zone.B, ChunkTemplate.Zone.C, ChunkTemplate.Zone.D]:
		var counts := [0, 0, 0, 0, 0]
		var rng := RandomNumberGenerator.new()
		rng.seed = 42 + zone
		for _i in 10000:
			counts[RelicSource.roll_tier(zone, rng) - 1] += 1
		var odds: Array = RelicSource.ZONE_ODDS[zone]
		for index in 5:
			var expected: float = float(odds[index])
			if expected == 0.0:
				assert_eq(counts[index], 0, "zone %d tier %d" % [zone, index + 1])
			else:
				var actual: float = 100.0 * float(counts[index]) / 10000.0
				assert_lt(absf(actual - expected), 2.0, "zone %d tier %d: %.2f vs %.0f" % [zone, index + 1, actual, expected])


func test_req_relic_004_identity_is_picked_within_the_tier():
	assert_eq(RelicSource.all_relics().size(), 15)
	for tier in range(1, 6):
		assert_eq(RelicSource.of_tier(tier).size(), 3)
	var seen := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for tier in range(1, 6):
		for _i in 200:
			var def := RelicSource.pick_def(tier, rng)
			assert_eq(def.tier, tier)
			seen[def.id] = true
			var treasure := RelicSource.roll_treasure(ChunkTemplate.Zone.B, rng)
			assert_false(treasure.relic_id.is_empty())
			var def_tier := -1
			for relic in RelicSource.all_relics():
				if relic.id == treasure.relic_id:
					def_tier = relic.tier
					break
			assert_eq(def_tier, treasure.dots, treasure.relic_id)
	assert_eq(seen.size(), 15, "all 15 identities appear")


func test_req_tile_018_signature_hazard_counts_per_stratum():
	for stratum_number in range(1, 6):
		var row := StratumTable.at(stratum_number)
		for seed_value in 300:
			var graph := ChunkAssembler.assemble(seed_value, row.depth, stratum_number)
			var silt := 0
			var snag := 0
			var toxic := 0
			for placed in graph.placements():
				if placed.tile.has_silt_cloud:
					silt += 1
				if placed.tile.has_cable_snag:
					snag += 1
				if placed.tile.has_toxic_pocket:
					toxic += 1
			var expected: Array[int] = [0, 0, 0]
			match stratum_number:
				2:
					expected = [3, 0, 0] as Array[int]
				3:
					expected = [0, 2, 0] as Array[int]
				4:
					expected = [0, 0, 2] as Array[int]
				5:
					expected = [1, 1, 1] as Array[int]
			assert_eq([silt, snag, toxic], expected, "stratum %d seed %d" % [stratum_number, seed_value])
			assert_true(_reaches_floor(graph), "stratum %d seed %d has no walk to the floor" % [stratum_number, seed_value])


func test_req_relic_006_vault_jackpot_is_five_dot():
	for seed_value in 100:
		var graph := ChunkAssembler.assemble(seed_value, 18, 5)
		var hoard := 0
		for placed in graph.placements():
			if placed.depth < 17 or not placed.tile.is_mystery():
				continue
			hoard += 1
			assert_eq(placed.tile.highest_dots(), 5, "seed %d depth %d" % [seed_value, placed.depth])
		assert_gt(hoard, 0, "seed %d has a Zone D hoard" % seed_value)


func _reaches_floor(graph: TrenchGraph) -> bool:
	var depth := 0
	for _step in graph.length() + 4:
		if depth >= graph.length():
			return true
		var plan := WalkPlan.plan(graph, depth, Direction.DOWN, 8)
		if plan.end_depth <= depth:
			return false
		depth = plan.end_depth
	return depth >= graph.length()
