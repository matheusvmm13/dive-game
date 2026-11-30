extends GutTest

const SEEDS := 40
const LEFT := ForkBlock.LEFT
const RIGHT := ForkBlock.RIGHT


func _zone_of(depth: int) -> int:
	return floori((depth - 1) / 6.0) + 1


## Every tile with its depth and where it sits: "single", "left" or "right"
## (fork lane), plus which fork it belongs to.
func _entries(g: TrenchGraph) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var depth := 0
	var fork_index := 0
	for segment in g.segments:
		if segment is ForkBlock:
			for i in segment.left.size():
				out.append({"depth": depth + 1 + i, "tile": segment.left[i], "kind": "left", "fork": fork_index})
			for i in segment.right.size():
				out.append({"depth": depth + 1 + i, "tile": segment.right[i], "kind": "right", "fork": fork_index})
			depth += segment.left.size()
			fork_index += 1
		else:
			depth += 1
			out.append({"depth": depth, "tile": segment, "kind": "single", "fork": -1})
	return out


func _each_seed(check: Callable) -> void:
	for s in SEEDS:
		check.call(s, TrenchGenerator.generate(s))


func _currents(g: TrenchGraph) -> Array[Dictionary]:
	return _entries(g).filter(func(e): return e.tile.has_current())


func test_layout_is_24_rows_with_two_forks_of_three_and_four_rows():
	_each_seed(func(s: int, g: TrenchGraph):
		var forks: Array[ForkBlock] = []
		for segment in g.segments:
			if segment is ForkBlock:
				forks.append(segment)
		assert_eq(forks.size(), 2, "seed %d" % s)
		assert_eq(forks[0].left.size(), 3)
		assert_eq(forks[0].right.size(), 3)
		assert_eq(forks[1].left.size(), 4)
		assert_eq(forks[1].right.size(), 4)
		assert_eq(g.fork_entry_depth(0, []), 8, "fork 1 covers depth 8-10")
		assert_eq(g.fork_entry_depth(1, []), 14, "fork 2 covers depth 14-17")
		assert_eq(g.length([LEFT, LEFT]), 24)
		assert_eq(g.length([RIGHT, RIGHT]), 24)
		assert_eq(g.length([LEFT, RIGHT]), 24))


func test_main_route_holds_21_hidden_treasures_in_the_gdd_tier_counts_and_bands():
	_each_seed(func(s: int, g: TrenchGraph):
		var counts := {1: 0, 2: 0, 3: 0, 4: 0}
		var total := 0
		for depth in range(1, 25):
			var tile := g.tile_at(depth, [LEFT, LEFT])
			if tile.treasures.is_empty():
				continue
			assert_eq(tile.treasures.size(), 1)
			assert_false(tile.revealed, "mystery tiles start hidden")
			var treasure := tile.treasures[0]
			counts[treasure.tier] += 1
			total += 1
			assert_eq(treasure.tier, _zone_of(depth), "tier follows its depth band (seed %d depth %d)" % [s, depth])
			var range_: Vector2i = Treasure.POINT_RANGES[treasure.tier]
			assert_true(treasure.points >= range_.x and treasure.points <= range_.y, "points in range")
		assert_eq(total, 21, "seed %d" % s)
		assert_eq(counts, {1: 6, 2: 6, 3: 5, 4: 4}, "seed %d" % s))


func test_there_are_seven_currents_placed_per_zone_as_the_gdd_says():
	_each_seed(func(s: int, g: TrenchGraph):
		var found := {}
		for e in _currents(g):
			var key := "z%d %s %s%d" % [_zone_of(e.depth), e.kind, "v" if e.tile.current_dir == Direction.DOWN else "^", e.tile.current_strength]
			found[key] = found.get(key, 0) + 1
		var expected := {
			"z1 single ^1": 1,
			"z2 right v1": 1, "z2 left ^1": 1,
			"z3 right v2": 1, "z3 single v1": 1,
			"z4 single v2": 1, "z4 single ^2": 1,
		}
		assert_eq(found, expected, "seed %d" % s)
		assert_eq(_currents(g).size(), 7))


func test_currents_never_sit_on_depth_one_or_the_last_row_of_single_file():
	_each_seed(func(_s: int, g: TrenchGraph):
		for e in _currents(g):
			if e.kind == "single":
				assert_true(e.depth > 1 and e.depth < 24, "single-file current at depth %d" % e.depth))


func test_three_vents_one_each_in_zones_two_three_four_never_at_depth_one_or_trench_end():
	_each_seed(func(s: int, g: TrenchGraph):
		var vents := _entries(g).filter(func(e): return e.tile.has_vent)
		assert_eq(vents.size(), 3, "seed %d" % s)
		var zones := vents.map(func(e): return _zone_of(e.depth))
		zones.sort()
		assert_eq(zones, [2, 3, 4])
		for e in vents:
			assert_true(e.depth > 1 and e.depth < 24)
			if _zone_of(e.depth) == 3:
				assert_eq(e.kind, "left", "zone 3's vent is in fork 2's safe lane")
				assert_eq(e.fork, 1)
			else:
				assert_eq(e.kind, "single"))


func test_a_tile_never_carries_more_than_one_terrain_feature():
	_each_seed(func(_s: int, g: TrenchGraph):
		for e in _entries(g):
			var t: TrenchTile = e.tile
			var features := int(t.has_current()) + int(t.has_vent) + int(t.has_gadget_cache)
			assert_true(features <= 1, "depth %d has %d features" % [e.depth, features]))


func test_risky_lanes_upgrade_one_or_two_treasures_and_hold_one_cache_and_one_down_current():
	_each_seed(func(s: int, g: TrenchGraph):
		var base_tier := {0: 2, 1: 3}
		var down_strength := {0: 1, 1: 2}
		for fork in 2:
			var lane := _entries(g).filter(func(e): return e.kind == "right" and e.fork == fork)
			var upgraded := 0
			var caches := 0
			var downs := 0
			for e in lane:
				var t: TrenchTile = e.tile
				assert_eq(t.treasures.size(), 1, "every risky tile holds loot")
				var tier := t.treasures[0].tier
				assert_true(tier == base_tier[fork] or tier == base_tier[fork] + 1)
				upgraded += int(tier == base_tier[fork] + 1)
				caches += int(t.has_gadget_cache)
				if t.has_current():
					downs += 1
					assert_eq(t.current_dir, Direction.DOWN)
					assert_eq(t.current_strength, down_strength[fork])
			assert_true(upgraded >= 1 and upgraded <= 2, "seed %d fork %d upgraded %d" % [s, fork, upgraded])
			assert_eq(caches, 1)
			assert_eq(downs, 1))


func test_safe_lanes_hold_no_gadget_cache():
	_each_seed(func(_s: int, g: TrenchGraph):
		for e in _entries(g):
			if e.kind != "right":
				assert_false(e.tile.has_gadget_cache))


func test_generation_is_deterministic_for_a_seed_and_varies_between_seeds():
	var Factory := preload("res://tests/support/trench_factory.gd")
	assert_eq(Factory.describe(TrenchGenerator.generate(7)), Factory.describe(TrenchGenerator.generate(7)))
	var distinct := {}
	for s in 10:
		distinct[Factory.describe(TrenchGenerator.generate(s))] = true
	assert_true(distinct.size() >= 9, "different seeds give different trenches")


func test_a_fresh_trench_is_ready_for_a_run():
	var run := RunLoop.new(TrenchGenerator.generate(3))
	assert_true(run.begin_dive())
	assert_eq(run.resolver.trench_end(), 24)
	for e in _entries(run.resolver.trench):
		assert_false(e.tile.vent_dormant)
		assert_false(e.tile.empty_sand)
