extends GutTest


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _chunk(parts: Array, zone: int = ChunkTemplate.Zone.B, tag: String = ChunkTemplate.TAG_OBSTACLE) -> ChunkTemplate:
	return ChunkTemplate.make("T_01", "Test", zone, tag, parts)


func test_a_plain_chunk_is_as_tall_as_it_has_tiles():
	assert_eq(_chunk([".1.2"]).height(), 4)
	assert_eq(_chunk([".", "1c"]).height(), 3, "several plain parts add up")


func test_a_fork_part_is_as_tall_as_one_of_its_equal_lanes():
	var chunk := _chunk([["...", "232"]], ChunkTemplate.Zone.B, ChunkTemplate.TAG_FORK)
	assert_eq(chunk.height(), 3)
	assert_true(chunk.is_fork())
	assert_false(_chunk([".1"]).is_fork())


func test_a_chunk_can_mix_plain_rows_and_a_fork():
	var chunk := _chunk([".", ["12", ".."], "3"], ChunkTemplate.Zone.B, ChunkTemplate.TAG_FORK)
	assert_eq(chunk.height(), 4)


func test_unequal_lanes_unknown_symbols_and_empty_chunks_are_invalid():
	assert_true(_chunk([".1."]).is_valid())
	assert_false(_chunk([["..", "..."]]).is_valid())
	assert_false(_chunk(["..x"]).is_valid())
	assert_false(_chunk([]).is_valid())
	assert_false(_chunk([""]).is_valid())


func test_each_symbol_builds_the_right_terrain():
	var graph := TrenchGraph.new()
	_chunk([".1cv><"]).build_into(graph, _rng())
	assert_true(graph.tile_at(1).is_empty_sand())
	assert_true(graph.tile_at(2).is_mystery(), "digit marks a relic slot; zone odds set the tier")
	assert_false(graph.tile_at(2).treasures[0].relic_id.is_empty())
	assert_true(graph.tile_at(3).has_coral)
	assert_true(graph.tile_at(4).has_vent)
	assert_eq(graph.tile_at(5).current_dir, Direction.DOWN)
	assert_eq(graph.tile_at(6).current_dir, Direction.UP)
	assert_true(graph.tile_at(5).has_current(), "generated currents push 1, as locked")


func test_mystery_points_are_rolled_inside_the_tier():
	for seed_value in 30:
		var graph := TrenchGraph.new()
		_chunk(["12345"]).build_into(graph, _rng(seed_value))
		for depth in range(1, 6):
			var treasure := graph.tile_at(depth).treasures[0]
			var range_: Vector2i = Treasure.POINT_RANGES[treasure.dots]
			assert_between(treasure.points, range_.x, range_.y)


func test_the_same_rng_state_rolls_the_same_loot():
	var a := TrenchGraph.new()
	var b := TrenchGraph.new()
	_chunk(["5555"]).build_into(a, _rng(9))
	_chunk(["5555"]).build_into(b, _rng(9))
	for depth in range(1, 5):
		assert_eq(a.tile_at(depth).treasures[0].points, b.tile_at(depth).treasures[0].points)


func test_a_fork_part_builds_two_lanes_a_playable_branch_and_merge():
	var graph := TrenchGraph.new()
	_chunk([".", ["1.2", "3c."], "4"], ChunkTemplate.Zone.B, ChunkTemplate.TAG_FORK).build_into(graph, _rng())
	var forks := graph.forks()
	assert_eq(forks.size(), 1)
	assert_eq(forks[0].start, 2)
	assert_eq([forks[0].lane_length(0), forks[0].lane_length(1)], [3, 3])
	assert_true(graph.tile_at(5).is_mystery(), "the plain row after the fork merges back in")
	assert_eq(graph.length(), 5)
	graph.choose_lane(0, 1)
	assert_eq(graph.length(), 5, "either lane reaches the same merge depth")
	assert_true(graph.tile_at(2).is_mystery(), "digit marks a relic slot; zone odds set the tier")
	assert_true(graph.tile_at(3).has_coral)
	assert_true(graph.tile_at(5).is_mystery())
