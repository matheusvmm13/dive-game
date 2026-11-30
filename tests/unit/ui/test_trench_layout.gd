extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_one_cell_per_tile_with_its_depth():
	var dive := Factory.dive("..3.>c.v", 0)
	var cells := TrenchLayout.cells(dive)
	assert_eq(cells.size(), 8)
	assert_eq(cells[0].depth, 1)
	assert_eq(cells[7].depth, 8)


func test_a_face_down_mystery_shows_only_its_dots():
	var dive := Factory.dive("..3", 0)
	var cell := TrenchLayout.cells(dive)[2]
	assert_eq(cell.dots, 3)
	assert_eq(cell.points, -1)
	assert_eq(cell.treasure_count, 1)


func test_sonar_reveals_the_points():
	var dive := Factory.dive("..3", 0)
	dive.trench.tile_at(3).revealed = true
	assert_eq(TrenchLayout.cells(dive)[2].points, Treasure.POINT_RANGES[3].x)


func test_terrain_flags_come_through():
	var dive := Factory.dive(".>c<v", 0)
	var cells := TrenchLayout.cells(dive)
	assert_true(cells[0].is_sand)
	assert_eq(cells[1].current_dir, Direction.DOWN)
	assert_true(cells[2].has_coral)
	assert_false(cells[2].is_sand)
	assert_eq(cells[3].current_dir, Direction.UP)
	assert_true(cells[4].has_vent)


func test_a_ruin_stack_is_face_up_with_its_combined_points():
	var dive := Factory.dive("...", 0)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	dive.trench.deposit_ruin_stack(loot)
	var cell := TrenchLayout.cells(dive)[2]
	assert_true(cell.is_stack)
	assert_eq([cell.dots, cell.points, cell.treasure_count], [4, 18, 2])


func test_rows_include_the_submarine():
	assert_eq(TrenchLayout.total_rows(Factory.dive("....", 0)), 5)


func test_the_view_follows_the_diver_without_scrolling_past_either_end():
	assert_eq(TrenchLayout.first_visible_row(0, 16, 30), 0)
	assert_eq(TrenchLayout.first_visible_row(12, 16, 30), 7)
	assert_eq(TrenchLayout.first_visible_row(29, 16, 30), 14)
	assert_eq(TrenchLayout.first_visible_row(5, 16, 15), 0, "a short trench never scrolls")
