extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_straight_trench_length_counts_rows():
	var g := Factory.straight(24)
	assert_eq(g.length([]), 24)


func test_tile_at_uses_one_based_depth_and_has_no_tile_at_sub_or_past_end():
	var g := Factory.straight(3)
	assert_null(g.tile_at(0, []), "depth 0 is the submarine")
	assert_not_null(g.tile_at(1, []))
	assert_not_null(g.tile_at(3, []))
	assert_null(g.tile_at(4, []), "past TrenchEnd")
