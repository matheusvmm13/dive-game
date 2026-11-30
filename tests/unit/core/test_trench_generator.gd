extends GutTest


func _count(graph: TrenchGraph, test: Callable) -> int:
	var total := 0
	for tile in graph.tiles:
		if test.call(tile):
			total += 1
	return total


func _signature(graph: TrenchGraph) -> String:
	var parts: Array[String] = []
	for tile in graph.tiles:
		parts.append("%d:%d:%d:%d:%d" % [tile.highest_dots(), tile.treasures[0].points if tile.is_mystery() else 0,
			tile.current_dir, 1 if tile.has_vent else 0, 1 if tile.has_coral else 0])
	return ",".join(parts)


func test_the_same_seed_makes_the_same_trench_and_other_seeds_differ():
	assert_eq(_signature(TrenchGenerator.generate(7)), _signature(TrenchGenerator.generate(7)))
	var signatures := {}
	for seed_value in 8:
		signatures[_signature(TrenchGenerator.generate(seed_value))] = true
	assert_gt(signatures.size(), 5)


func test_the_trench_has_the_planned_composition():
	for seed_value in 20:
		var graph := TrenchGenerator.generate(seed_value)
		assert_eq(graph.length(), TrenchGenerator.LENGTH)
		assert_eq(_count(graph, func(t: TrenchTile) -> bool: return t.is_mystery()), TrenchGenerator.MYSTERIES)
		assert_eq(_count(graph, func(t: TrenchTile) -> bool: return t.current_dir == Direction.DOWN), 1)
		assert_eq(_count(graph, func(t: TrenchTile) -> bool: return t.current_dir == Direction.UP), 1)
		assert_eq(_count(graph, func(t: TrenchTile) -> bool: return t.has_vent), 1)
		assert_eq(_count(graph, func(t: TrenchTile) -> bool: return t.has_coral), 2)
		assert_eq(_count(graph, func(t: TrenchTile) -> bool: return t.is_empty_sand()),
			TrenchGenerator.LENGTH - TrenchGenerator.MYSTERIES - 5)


func test_every_mystery_is_face_down_with_points_inside_its_dot_range():
	for seed_value in 20:
		for tile in TrenchGenerator.generate(seed_value).tiles:
			if not tile.is_mystery():
				continue
			assert_false(tile.revealed)
			var range_: Vector2i = Treasure.POINT_RANGES[tile.highest_dots()]
			assert_between(tile.treasures[0].points, range_.x, range_.y)


func test_treasure_grows_richer_with_depth():
	for seed_value in 20:
		var graph := TrenchGenerator.generate(seed_value)
		for depth in range(1, graph.length() + 1):
			var tile := graph.tile_at(depth)
			if not tile.is_mystery():
				continue
			var dots := tile.highest_dots()
			if depth <= TrenchGenerator.SHALLOW_END:
				assert_between(dots, 1, 2)
			elif depth <= TrenchGenerator.MID_END:
				assert_between(dots, 2, 4)
			else:
				assert_between(dots, 3, 5)


func test_the_bottom_tile_is_a_rich_mystery_and_the_first_tile_is_safe():
	for seed_value in 20:
		var graph := TrenchGenerator.generate(seed_value)
		var bottom := graph.tile_at(graph.length())
		assert_true(bottom.is_mystery())
		assert_gte(bottom.highest_dots(), 4)
		var first := graph.tile_at(1)
		assert_false(first.has_coral or first.has_current() or first.has_vent)


func test_a_generated_dive_can_be_played_end_to_end():
	var loop := RunLoop.new(TrenchGenerator.generate(3), LevelConfig.for_seed(3), 3)
	loop.begin_dive()
	var report := TurnMachine.execute(loop.resolver, TurnAction.propellers(5, 0, Direction.DOWN, 5))
	assert_true(report.legal, report.detail)
