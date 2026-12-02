extends GutTest

## TrenchGenerator is a thin facade over the chunk assembler: free levels call it,
## tutorials and lessons never do.


func _signature(graph: TrenchGraph) -> String:
	var parts: Array[String] = []
	for tile in graph.all_tiles():
		parts.append("%d:%d:%d" % [tile.highest_dots(), tile.treasures[0].points if tile.is_mystery() else 0, tile.current_dir])
	return ",".join(parts)


func test_the_facade_returns_what_the_assembler_builds():
	for seed_value in [0, 1, 7, 99]:
		assert_eq(_signature(TrenchGenerator.generate(seed_value)), _signature(ChunkAssembler.assemble(seed_value)))


func test_the_facade_keeps_the_depth_zones_the_ui_colours_by():
	assert_eq(TrenchGenerator.LENGTH, 18)
	assert_eq(TrenchGenerator.SHALLOW_END, 4)
	assert_eq(TrenchGenerator.MID_END, 16)


func test_the_same_seed_makes_the_same_trench_and_other_seeds_differ():
	assert_eq(_signature(TrenchGenerator.generate(7)), _signature(TrenchGenerator.generate(7)))
	var signatures := {}
	for seed_value in 8:
		signatures[_signature(TrenchGenerator.generate(seed_value))] = true
	assert_gt(signatures.size(), 5)


func test_the_first_tile_is_safe_and_the_bottom_is_a_rich_mystery():
	for seed_value in 20:
		var graph := TrenchGenerator.generate(seed_value)
		var first := graph.tile_at(1)
		assert_false(first.has_coral or first.has_current() or first.has_vent)
		var bottom := graph.tile_at(graph.length())
		assert_true(bottom.is_mystery())
		assert_between(bottom.highest_dots(), 3, 5, "zone D odds")


func test_a_generated_dive_can_be_played_end_to_end():
	var loop := RunLoop.new(TrenchGenerator.generate(3), StratumConfig.for_level(0), 3)
	loop.begin_dive()
	var report := TurnMachine.execute(loop.resolver, TurnAction.propellers(5, 0, Direction.DOWN, 5))
	assert_true(report.legal, report.detail)


func test_free_levels_get_a_chunk_trench_from_the_session():
	var session := GameSession.new(5)
	assert_eq(session.run.trench.length(), 10, "the first free level is the ten-tile ramp step")
	assert_eq(session.run.trench.forks().size(), 1)


func test_tutorial_lessons_stay_scripted_whatever_the_seed():
	for lesson in range(1, TutorialCampaign.LEVEL_COUNT + 1):
		var first := GameSession.new(1)
		var second := GameSession.new(999)
		first.start_tutorial(lesson)
		second.start_tutorial(lesson)
		assert_eq(_signature(first.run.trench), _signature(second.run.trench), "lesson %d" % lesson)
		assert_eq(first.run.trench.all_tiles().size(), TutorialCampaign.trench(lesson).all_tiles().size())
		assert_ne(first.run.trench.length(), TrenchGenerator.LENGTH, "lesson %d is not a generated trench" % lesson)


func test_the_facade_passes_the_depth_through_and_defaults_to_full():
	assert_eq(TrenchGenerator.generate(4).length(), 18)
	for length in [10, 14, 18]:
		assert_eq(_signature(TrenchGenerator.generate(4, length)), _signature(ChunkAssembler.assemble(4, length)))
		assert_eq(TrenchGenerator.generate(4, length).length(), length)
