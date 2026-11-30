extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _dive(spec: String, depth: int = 0) -> TurnResolver:
	var tr := TurnResolver.new()
	tr.set_trench(Factory.trench(spec))
	tr.start_dive()
	tr.depth = depth
	return tr


func test_every_tile_costs_one_movement_and_the_walk_stops_at_the_bottom():
	var tr := _dive("......", 2)
	var plan: WalkPlan = tr.walk(Direction.DOWN, 3)
	assert_eq([tr.depth, plan.moved(), plan.points_spent], [5, 3, 3])
	tr.walk(Direction.DOWN, 5)
	assert_eq(tr.depth, 6, "cannot go past the last tile")


func test_walking_up_into_the_submarine_surfaces():
	var tr := _dive("......", 2)
	tr.walk(Direction.UP, 5)
	assert_eq(tr.depth, 0)
	assert_true(tr.extracted)


func test_staying_at_the_submarine_is_not_surfacing():
	var tr := _dive("....", 0)
	tr.walk(Direction.UP, 3)
	assert_false(tr.extracted)
	assert_eq(tr.depth, 0)


func test_brittle_coral_costs_one_extra_movement_and_becomes_empty_sand():
	var tr := _dive("..c...", 2)
	var plan: WalkPlan = tr.walk(Direction.DOWN, 2)
	assert_eq(tr.depth, 3, "one movement to smash, one to step in")
	assert_eq(plan.smashed, [3] as Array[int])
	assert_true(tr.trench.tile_at(3).is_empty_sand())
	assert_false(tr.trench.tile_at(3).has_coral)


func test_with_one_movement_left_you_can_only_smash_the_coral():
	var tr := _dive("..c...", 2)
	tr.walk(Direction.DOWN, 1)
	assert_eq(tr.depth, 2, "stayed put")
	assert_true(tr.trench.tile_at(3).is_empty_sand(), "but the coral is gone for good")
	tr.walk(Direction.DOWN, 1)
	assert_eq(tr.depth, 3, "now it is an ordinary tile")


func test_coral_in_the_middle_of_a_long_walk_costs_one_extra():
	var tr := _dive("..c...", 1)
	tr.walk(Direction.DOWN, 4) # tile 2 (1), smash (1), tile 3 (1), tile 4 (1)
	assert_eq(tr.depth, 4)


func test_coral_blocks_walking_up_as_well():
	var tr := _dive("c....", 2)
	tr.walk(Direction.UP, 1)
	assert_eq(tr.depth, 2, "spent the movement smashing the coral above")
	assert_false(tr.trench.tile_at(1).has_coral)
	tr.walk(Direction.UP, 1)
	assert_eq(tr.depth, 1)


func test_planning_a_walk_changes_nothing():
	var tr := _dive("..c.v.", 1)
	var plan: WalkPlan = tr.plan_walk(Direction.DOWN, 5)
	assert_eq(plan.end_depth, 5)
	assert_eq(tr.depth, 1)
	assert_true(tr.trench.tile_at(3).has_coral)
	assert_eq(tr.o2, 25)


func test_a_vent_restores_two_oxygen_when_crossed_or_stopped_on():
	var crossing := _dive("..v...", 1)
	crossing.o2 = 10
	crossing.walk(Direction.DOWN, 4)
	assert_eq(crossing.o2, 12)
	var stopping := _dive("..v...", 1)
	stopping.o2 = 10
	stopping.walk(Direction.DOWN, 2)
	assert_eq(stopping.o2, 12)


func test_vent_oxygen_is_capped_at_the_maximum():
	var tr := _dive("v....", 0)
	tr.o2 = 24
	tr.walk(Direction.DOWN, 1)
	assert_eq(tr.o2, 25)


func test_a_vent_adds_one_weight_penalty_for_the_next_turn():
	var tr := _dive("v.v...", 0)
	tr.walk(Direction.DOWN, 3)
	assert_eq(tr.weight_penalty_next, 2, "one per vent crossed")
	assert_eq(tr.weight_penalty, 0, "nothing this turn")


func test_standing_on_a_vent_does_not_trigger_it_again():
	var tr := _dive("v....", 0)
	tr.walk(Direction.DOWN, 1)
	tr.o2 = 10
	tr.weight_penalty_next = 0
	tr.walk(Direction.DOWN, 0)
	assert_eq(tr.o2, 10)
	assert_eq(tr.weight_penalty_next, 0)


# --- end-of-turn ocean currents ---------------------------------------------------

func test_ending_a_turn_on_a_current_pushes_one_tile_in_its_direction():
	var down := _dive("..>...", 3)
	assert_eq(down.resolve_tiles(), Direction.DOWN)
	assert_eq(down.depth, 4)
	var up := _dive("..<...", 3)
	assert_eq(up.resolve_tiles(), Direction.UP)
	assert_eq(up.depth, 2)


func test_a_plain_tile_does_not_push():
	var tr := _dive("......", 3)
	assert_eq(tr.resolve_tiles(), 0)
	assert_eq(tr.depth, 3)


func test_a_current_never_chains_into_the_next_one():
	var tr := _dive(">>....", 1)
	tr.resolve_tiles()
	assert_eq(tr.depth, 2)


func test_a_current_cannot_push_past_the_trench_bottom():
	var tr := _dive("...>", 4)
	tr.resolve_tiles()
	assert_eq(tr.depth, 4)


func test_a_current_can_carry_the_diver_up_to_the_submarine():
	var tr := _dive("<...", 1)
	tr.resolve_tiles()
	assert_eq(tr.depth, 0)
	assert_true(tr.extracted)


func test_a_current_cannot_push_through_brittle_coral():
	var tr := _dive(">c..", 1)
	tr.resolve_tiles()
	assert_eq(tr.depth, 1)
	assert_true(tr.trench.tile_at(2).has_coral)


func test_a_push_onto_a_vent_triggers_it():
	var tr := _dive(">v..", 1)
	tr.o2 = 10
	tr.resolve_tiles()
	assert_eq(tr.o2, 12)


# --- strength-2 currents (teaching levels) -------------------------------------------

func _strong(spec: String, depth: int, strength: int = 2) -> TurnResolver:
	var tr := _dive(spec, depth)
	for tile in tr.trench.tiles:
		if tile.has_current():
			tile.current_strength = strength
	return tr


func test_a_current_pushes_one_tile_by_default():
	assert_eq(TrenchTile.current(Direction.DOWN).current_strength, 1)


func test_a_strength_two_current_pushes_two_tiles():
	var tr := _strong("..>.....", 3)
	tr.depth = 3
	tr.trench.tile_at(3).current_strength = 2
	assert_eq(tr.resolve_tiles(), Direction.DOWN)
	assert_eq(tr.depth, 5)


func test_a_strong_push_stops_before_coral_and_at_the_trench_end():
	var blocked := _strong("..>c...", 3)
	blocked.resolve_tiles()
	assert_eq(blocked.depth, 3, "coral right behind the current: no push")
	var coral_second := _strong("..>.c..", 3)
	coral_second.resolve_tiles()
	assert_eq(coral_second.depth, 4, "one tile, then the coral stops it")
	var end := _strong("..>.", 3)
	end.resolve_tiles()
	assert_eq(end.depth, 4)


func test_a_strong_current_can_carry_the_diver_up_to_the_submarine():
	var tr := _strong("<...", 1)
	tr.resolve_tiles()
	assert_eq(tr.depth, 0)
	assert_true(tr.extracted)


func test_a_strong_push_triggers_a_vent_it_passes_over():
	var tr := _strong("..>v.", 3)
	tr.o2 = 10
	tr.resolve_tiles()
	assert_eq(tr.depth, 5)
	assert_eq(tr.o2, 12)


func test_the_push_distance_is_reported_for_the_turn():
	var tr := _strong("..>.....", 3)
	tr.depth = 2
	tr.begin_turn()
	var report := TurnMachine.simulate(tr, TurnAction.propellers(5, 0, Direction.DOWN, 1))
	assert_eq(report.depth_after_action, 3)
	assert_eq(report.pushed_by_current, 2)
	assert_eq(report.depth, 5)


func test_a_flipped_strong_current_keeps_its_strength():
	var tile := TrenchTile.current(Direction.DOWN, 2)
	tile.flip_current()
	assert_eq([tile.current_dir, tile.current_strength], [Direction.UP, 2])
	assert_eq(tile.clone().current_strength, 2)
