extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _cell(spec: String, depth: int = 1) -> TrenchLayout.Cell:
	return TrenchLayout.cells(Factory.dive(spec, 0))[depth - 1]


func test_each_terrain_names_itself_and_its_rule():
	assert_eq(TileLabels.for_cell(_cell("c")), "CORAL +1 MOVE")
	assert_eq(TileLabels.for_cell(_cell("v")), "VENT +2 O2")
	assert_eq(TileLabels.for_cell(_cell(">")), "CURRENT")
	assert_eq(TileLabels.for_cell(_cell(".")), "SAND")


func test_cable_snag_and_toxic_pocket_name_their_costs():
	var snag := Factory.dive(".", 0)
	snag.trench.tile_at(1).empty_sand = false
	snag.trench.tile_at(1).has_cable_snag = true
	assert_eq(TileLabels.for_cell(TrenchLayout.cells(snag)[0]), "SNAG +1 MOVE")
	var toxic := Factory.dive(".", 0)
	toxic.trench.tile_at(1).empty_sand = false
	toxic.trench.tile_at(1).has_toxic_pocket = true
	assert_eq(TileLabels.for_cell(TrenchLayout.cells(toxic)[0]), "TOXIC -2 O2")


func test_a_face_down_relic_is_hidden_and_a_revealed_one_shows_its_points():
	var dive := Factory.dive("3", 0)
	assert_eq(TileLabels.for_cell(TrenchLayout.cells(dive)[0]), "HIDDEN RELIC")
	dive.trench.tile_at(1).revealed = true
	assert_eq(TileLabels.for_cell(TrenchLayout.cells(dive)[0]), "RELIC %d PTS" % Treasure.POINT_RANGES[3].x)


func test_a_ruin_stack_counts_its_relics():
	var dive := Factory.dive("..", 0)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	dive.trench.deposit_lost_loot(loot)
	assert_eq(TileLabels.for_cell(TrenchLayout.cells(dive)[1]), "RUIN STACK x2 18 PTS")


func test_narrow_lane_tiles_get_shorter_labels():
	assert_eq(TileLabels.for_cell(_cell("c"), true), "CORAL +1")
	assert_eq(TileLabels.for_cell(_cell("v"), true), "VENT +2")
	assert_eq(TileLabels.for_cell(_cell("."), true), "")
	var dive := Factory.dive("3", 0)
	dive.trench.tile_at(1).revealed = true
	assert_eq(TileLabels.for_cell(TrenchLayout.cells(dive)[0], true), "%d PTS" % Treasure.POINT_RANGES[3].x)
	assert_eq(TileLabels.for_cell(_cell("3"), true), "")


func test_labels_fit_their_tiles():
	for spec in [".", "c", "v", ">", "1", "5"]:
		var cell := _cell(spec)
		assert_lte(TileLabels.for_cell(cell).length(), 20)
		assert_lte(TileLabels.for_cell(cell, true).length(), 9)
