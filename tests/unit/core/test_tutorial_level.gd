extends GutTest

const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const PROPS := ConveyorState.ID_PROPELLERS


func _loop() -> RunLoop:
	var loop := RunLoop.new(TutorialLevel.trench(), TutorialLevel.level(), TutorialLevel.SEED)
	loop.state.starting_belt = TutorialLevel.belt_cards().duplicate()
	return loop


func _slot_of(loop: RunLoop, card_id: String) -> int:
	return loop.resolver.conveyor.slots.find(card_id) + 1


func test_the_tutorial_belt_is_rebreather_salvage_propellers():
	assert_eq(TutorialLevel.belt_cards(), ConveyorState.strings(ConveyorState.TUTORIAL_ORDER))
	assert_eq(ConveyorState.strings([REB, SALV, PROPS]), TutorialLevel.belt_cards())


func test_the_tutorial_level_gives_three_dives_and_a_small_quota():
	var level := TutorialLevel.level()
	assert_eq(level.dives, 3)
	assert_gt(level.quota, 0)
	assert_lt(level.quota, StratumConfig.quota_for_dives(2))


func test_the_trench_is_scripted_with_a_one_dot_mystery_three_tiles_down():
	var graph := TutorialLevel.trench()
	assert_true(graph.tile_at(1).is_empty_sand())
	assert_true(graph.tile_at(2).is_empty_sand())
	assert_true(graph.tile_at(3).is_mystery())
	assert_eq(graph.tile_at(3).highest_dots(), 1)


func test_the_trench_has_only_sand_and_mystery_tiles_so_no_extra_mechanic_appears():
	for tile in TutorialLevel.trench().tiles:
		assert_true(tile.is_mystery() or tile.is_empty_sand())
		assert_false(tile.is_unrevealed_mystery() and tile.treasures.size() != 1)


func test_every_treasure_value_is_inside_its_locked_range():
	for tile in TutorialLevel.trench().tiles:
		if tile.is_mystery():
			var range_: Vector2i = Treasure.POINT_RANGES[tile.highest_dots()]
			assert_between(tile.treasures[0].points, range_.x, range_.y)


func test_a_fresh_trench_each_call_so_a_replay_starts_clean():
	var first := TutorialLevel.trench()
	first.tile_at(3).take(first.tile_at(3).treasures[0])
	assert_true(TutorialLevel.trench().tile_at(3).is_mystery())


func test_the_dive_starts_at_the_submarine_with_three_cards_and_24_oxygen():
	var loop := _loop()
	loop.begin_dive()
	assert_eq(loop.resolver.depth, 0)
	assert_eq(loop.resolver.conveyor.slot_names(), TutorialLevel.belt_cards())
	assert_eq(_slot_of(loop, PROPS), 3)
	assert_eq(loop.resolver.o2, 24)


func test_propellers_in_slot_three_dive_three_tiles_onto_the_one_dot_mystery():
	var loop := _loop()
	loop.begin_dive()
	var report := TurnMachine.execute(loop.resolver, TurnAction.propellers(3, 0, Direction.DOWN, 3))
	assert_true(report.legal, report.reason)
	assert_eq(loop.resolver.depth, 3)
	assert_eq(loop.resolver.current_tile().highest_dots(), 1)
	assert_eq(loop.resolver.conveyor.slot_names(), ConveyorState.strings([PROPS, REB, SALV]), "the used card resets to Slot 1")
	assert_eq(_slot_of(loop, SALV), 3)
	assert_eq(loop.resolver.o2, 23)


func test_salvage_in_slot_three_then_grabs_the_relic_and_costs_extra_oxygen_each_turn():
	var loop := _loop()
	loop.begin_dive()
	TurnMachine.execute(loop.resolver, TurnAction.propellers(3, 0, Direction.DOWN, 3))
	var report := TurnMachine.execute(loop.resolver, TurnAction.salvage(3, 0, true))
	assert_true(report.legal, report.reason)
	assert_eq(loop.resolver.carried.size(), 1)
	assert_eq(loop.resolver.o2, 21, "the next turn drains 1 + 1 relic")


func test_the_whole_tutorial_level_can_be_won_with_the_three_card_belt_then_the_full_belt():
	var loop := _loop()
	loop.begin_dive()
	TurnMachine.execute(loop.resolver, TurnAction.propellers(3, 0, Direction.DOWN, 3))
	TurnMachine.execute(loop.resolver, TurnAction.salvage(3, 0, true))
	var guard := 0
	while not loop.resolver.extracted and guard < 12:
		var slot := _slot_of(loop, PROPS)
		var reach := mini(loop.resolver.depth, PropellersCard.budget(loop.resolver, slot))
		TurnMachine.execute(loop.resolver, TurnAction.propellers(slot, 0, Direction.UP, reach))
		guard += 1
	assert_true(loop.resolver.extracted, "the relic comes home")
	loop.end_dive()
	assert_eq(loop.state.archive_points, 0, "the points wait for the press")
	assert_eq(loop.trench.length(), 3, "sand and the emptied tile collapsed; three richer tiles remain")
	BenchHelper.bank_all_loop(loop)
	assert_eq(loop.state.archive_points, 3)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slot_names(), ConveyorState.strings(ConveyorState.DEFAULT_ORDER), "later dives use the full five-card belt")
