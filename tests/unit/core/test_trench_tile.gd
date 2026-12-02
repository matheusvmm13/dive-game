extends GutTest

# Locked rules §3: the tile kinds.

func test_a_mystery_tile_is_face_down_and_holds_one_treasure():
	var tile := TrenchTile.mystery(Treasure.of_dots(3, 8))
	assert_true(tile.is_mystery())
	assert_false(tile.revealed)
	assert_true(tile.is_unrevealed_mystery())
	assert_eq(tile.highest_dots(), 3)
	assert_false(tile.is_empty_sand())


func test_collecting_the_treasure_leaves_empty_sand():
	var loot := Treasure.of_dots(2, 5)
	var tile := TrenchTile.mystery(loot)
	tile.take(loot)
	assert_true(tile.is_empty_sand())
	assert_false(tile.is_mystery())


func test_empty_sand_is_the_only_tile_that_vanishes_in_a_collapse():
	assert_true(TrenchTile.sand().vanishes_on_collapse())
	assert_false(TrenchTile.mystery(Treasure.of_dots(1, 2)).vanishes_on_collapse())
	assert_false(TrenchTile.current(Direction.DOWN).vanishes_on_collapse())
	assert_false(TrenchTile.vent().vanishes_on_collapse())
	assert_false(TrenchTile.coral().vanishes_on_collapse())


func test_smashed_coral_becomes_empty_sand_for_good():
	var tile := TrenchTile.coral()
	assert_true(tile.has_coral)
	tile.smash()
	assert_false(tile.has_coral)
	assert_true(tile.is_empty_sand())


func test_a_ruin_stack_holds_many_treasures_and_reports_its_highest_dot():
	var tile := TrenchTile.lost_loot([Treasure.of_dots(2, 5), Treasure.of_dots(5, 20), Treasure.of_dots(1, 2)] as Array[Treasure])
	assert_true(tile.is_lost_loot)
	assert_true(tile.revealed, "a stack is face-up")
	assert_eq(tile.highest_dots(), 5)
	assert_false(tile.is_mystery())
	assert_false(tile.is_empty_sand())


func test_taking_the_whole_stack_leaves_empty_sand():
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(3, 8)]
	var tile := TrenchTile.lost_loot(loot)
	var taken := tile.take_stack()
	assert_eq(taken.size(), 2)
	assert_false(tile.is_lost_loot)
	assert_true(tile.is_empty_sand())


func test_ocean_current_has_a_direction_and_can_be_flipped_and_restored():
	var tile := TrenchTile.current(Direction.DOWN)
	assert_true(tile.has_current())
	tile.flip_current()
	assert_eq(tile.current_dir, Direction.UP)
	tile.restore_current()
	assert_eq(tile.current_dir, Direction.DOWN)


func test_dropping_a_treasure_onto_empty_sand_makes_a_face_up_mystery_tile():
	var tile := TrenchTile.sand()
	var loot := Treasure.of_dots(4, 13)
	tile.put(loot)
	assert_true(tile.is_mystery())
	assert_true(tile.revealed)
	assert_false(tile.is_empty_sand())


func test_clone_is_independent():
	var tile := TrenchTile.mystery(Treasure.of_dots(3, 8))
	var c := tile.clone()
	c.take(c.treasures[0])
	assert_true(tile.is_mystery())
	assert_true(c.is_empty_sand())


func test_req_tile_008_sealed_case_opens_at_strength_two():
	var tr := TurnResolver.new()
	tr.set_trench(_case_trench())
	tr.start_dive()
	tr.depth = 2
	assert_ne(SalvageCard.pickup_check(tr, 1), "")
	assert_eq(SalvageCard.pickup_check(tr, 2), "")
	var cells_before := tr.conveyor.power_cells
	SalvageCard.play_pickup(tr, 2)
	assert_true(tr.trench.tile_at(2).is_empty_sand())
	assert_false(tr.trench.tile_at(2).has_sealed_case)
	assert_eq(tr.conveyor.power_cells, cells_before + 1)
	assert_eq(tr.carried.size(), 0, "no backpack slot")


func _case_trench() -> TrenchGraph:
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add(TrenchTile.sealed_case())
	g.add(TrenchTile.sand())
	return g


func test_req_tile_009_silt_cloud_blocks_sonar_reading():
	var g := TrenchGraph.new()
	g.add(TrenchTile.sand())
	g.add(TrenchTile.silt_cloud(Treasure.of_dots(3, 8)))
	g.add(TrenchTile.mystery(Treasure.of_dots(2, 5)))
	g.add(TrenchTile.sand())
	var tr := TurnResolver.new()
	tr.set_trench(g)
	tr.start_dive()
	tr.depth = 0
	SonarCard.play(tr, 2)
	assert_false(tr.trench.tile_at(2).revealed, "silt counts toward X but stays hidden")
	assert_true(tr.trench.tile_at(3).revealed, "the second tile is revealed")
