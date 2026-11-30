extends GutTest

const REB := ConveyorState.ID_REBREATHER
const SALV := ConveyorState.ID_SALVAGE
const PROPS := ConveyorState.ID_PROPELLERS
const SONAR := ConveyorState.ID_SONAR


func _loop(level_number: int) -> RunLoop:
	var loop := RunLoop.new(TutorialCampaign.trench(level_number), TutorialCampaign.level(level_number), level_number)
	loop.state.starting_belt = TutorialCampaign.belt(level_number)
	return loop


func test_there_are_four_scripted_levels_and_level_one_is_the_original_tutorial():
	assert_eq(TutorialCampaign.LEVEL_COUNT, 4)
	assert_eq(TutorialCampaign.belt(1), TutorialLevel.BELT)
	assert_eq(TutorialCampaign.trench(1).length(), TutorialLevel.trench().length())
	assert_eq(TutorialCampaign.level(1).quota, TutorialLevel.QUOTA)


func test_every_level_has_a_name_dives_and_a_quota():
	for n in range(1, TutorialCampaign.LEVEL_COUNT + 1):
		assert_ne(TutorialCampaign.title(n), "")
		assert_gt(TutorialCampaign.level(n).dives, 1)
		assert_gt(TutorialCampaign.level(n).quota, 0)


func test_every_treasure_value_in_every_level_is_inside_its_locked_range():
	for n in range(1, TutorialCampaign.LEVEL_COUNT + 1):
		for tile in TutorialCampaign.trench(n).all_tiles():
			if tile.is_mystery():
				var range_: Vector2i = Treasure.POINT_RANGES[tile.highest_dots()]
				assert_between(tile.treasures[0].points, range_.x, range_.y, "level %d" % n)


func test_each_call_builds_a_fresh_trench():
	var first: TrenchGraph = TutorialCampaign.trench(2)
	first.tile_at(3).take(first.tile_at(3).treasures[0])
	assert_true(TutorialCampaign.trench(2).tile_at(3).is_mystery())


# --- level 2: Sonar in slot 4 ----------------------------------------------------------

func test_level_two_starts_with_four_cards_and_sonar_in_slot_four():
	var loop := _loop(2)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slot_names(), [REB, SALV, PROPS, SONAR])
	assert_eq(loop.resolver.conveyor.slots[3], SONAR)


func test_a_two_dot_tile_waits_ahead_of_the_first_sonar_ping():
	var graph: TrenchGraph = TutorialCampaign.trench(2)
	var first_two_dot := 0
	for depth in range(1, graph.length() + 1):
		if graph.tile_at(depth).is_mystery() and graph.tile_at(depth).highest_dots() == 2:
			first_two_dot = depth
			break
	assert_gt(first_two_dot, 0)
	assert_eq(first_two_dot, TutorialCampaign.SONAR_TARGET_DEPTH)


func test_the_first_sonar_play_reveals_the_two_dot_tile():
	var loop := _loop(2)
	loop.begin_dive()
	var report := TurnMachine.execute(loop.resolver, TurnAction.sonar(4, 0))
	assert_true(report.legal, report.reason)
	assert_true(loop.trench.tile_at(TutorialCampaign.SONAR_TARGET_DEPTH).revealed)
	assert_gt(report.revealed_count, 0)


func test_level_two_hands_the_full_belt_from_dive_two():
	var loop := _loop(2)
	loop.begin_dive()
	loop.resolver.extracted = true
	loop.end_dive()
	BenchHelper.bank_all_loop(loop)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slots.size(), 5)


# --- level 3: the fork ------------------------------------------------------------------------

func test_level_three_splits_right_below_the_submarine_into_a_safe_and_a_relic_lane():
	var graph: TrenchGraph = TutorialCampaign.trench(3)
	var forks: Array[TrenchGraph.ForkInfo] = graph.forks()
	assert_eq(forks.size(), 1)
	assert_eq(forks[0].start, 1, "the tile right before the split is the submarine")
	assert_lt(forks[0].lane_length(0), forks[0].lane_length(1), "the safe lane is the fast one")
	for tile in forks[0].lane_tiles(0):
		assert_true(tile.is_empty_sand(), "nothing risky or valuable in the safe lane")
	var relics := forks[0].lane_tiles(1).filter(func(t: TrenchTile) -> bool: return t.is_mystery())
	assert_eq(relics.size(), forks[0].lane_length(1), "the risky lane is all relics")


func test_level_three_uses_the_full_belt_and_adds_no_new_hazards():
	assert_eq(TutorialCampaign.belt(3).size(), 0)
	for tile in TutorialCampaign.trench(3).all_tiles():
		assert_false(tile.has_coral or tile.has_current() or tile.has_vent)


func test_both_lanes_of_level_three_can_be_dived_into():
	for lane in [0, 1]:
		var loop := _loop(3)
		loop.begin_dive()
		var action := TurnAction.propellers(5, 0, Direction.DOWN, 2).choosing_lane(0, lane)
		var report := TurnMachine.execute(loop.resolver, action)
		assert_true(report.legal, "lane %d: %s" % [lane, report.reason])
		assert_eq(loop.resolver.depth, 2)
		assert_eq(loop.trench.forks()[0].chosen, lane)


func test_the_safe_lane_gets_to_the_suffix_faster_than_the_relic_lane():
	var safe := _loop(3)
	var risky := _loop(3)
	safe.trench.choose_lane(0, 0)
	risky.trench.choose_lane(0, 1)
	assert_lt(safe.trench.length(), risky.trench.length())


# --- level 4: hazards ------------------------------------------------------------------------------

func test_level_four_has_coral_on_the_first_dive_and_a_strength_two_current_further_down():
	var graph: TrenchGraph = TutorialCampaign.trench(4)
	var coral_depth := 0
	var current_depth := 0
	for depth in range(1, graph.length() + 1):
		if graph.tile_at(depth).has_coral and coral_depth == 0:
			coral_depth = depth
		if graph.tile_at(depth).has_current() and current_depth == 0:
			current_depth = depth
	assert_gt(coral_depth, 0)
	assert_gt(current_depth, coral_depth)
	assert_eq(graph.tile_at(current_depth).current_strength, 2)
	assert_eq(graph.tile_at(current_depth).current_dir, Direction.DOWN)
	assert_lte(graph.length(), 9, "short enough for the tooltip strip under the trench")


func test_the_level_four_coral_is_in_range_of_a_full_propellers_play():
	var loop := _loop(4)
	loop.begin_dive()
	var plan := loop.resolver.plan_walk(Direction.DOWN, 5)
	assert_gt(plan.smashed.size(), 0)


func test_the_level_four_current_pushes_two_tiles_at_the_end_of_a_turn():
	var loop := _loop(4)
	loop.begin_dive()
	loop.resolver.depth = TutorialCampaign.CURRENT_DEPTH
	loop.resolver.resolve_tiles()
	assert_eq(loop.resolver.depth, TutorialCampaign.CURRENT_DEPTH + 2)
