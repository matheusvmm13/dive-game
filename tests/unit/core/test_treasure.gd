extends GutTest

# Locked rules §4: treasure tiers and the cost of carrying one.

func test_point_ranges_per_dot_level():
	assert_eq(Treasure.POINT_RANGES[1], Vector2i(2, 3))
	assert_eq(Treasure.POINT_RANGES[2], Vector2i(4, 6))
	assert_eq(Treasure.POINT_RANGES[3], Vector2i(7, 10))
	assert_eq(Treasure.POINT_RANGES[4], Vector2i(12, 15))
	assert_eq(Treasure.POINT_RANGES[5], Vector2i(18, 24))


func test_every_carried_treasure_costs_one_move_and_one_oxygen_whatever_its_dots():
	for dots in range(1, 6):
		var t := Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x)
		assert_eq(t.effective_weight(), 1, "%d-dot weight" % dots)
		assert_eq(t.effective_drain(), 1, "%d-dot drain" % dots)


func test_ballast_style_flags_zero_weight_and_drain_independently():
	var t := Treasure.of_dots(3, 8)
	t.weightless = true
	assert_eq([t.effective_weight(), t.effective_drain()], [0, 1])
	t.o2_free = true
	assert_eq([t.effective_weight(), t.effective_drain()], [0, 0])
	t.reset_dive_effects()
	assert_eq([t.effective_weight(), t.effective_drain()], [1, 1])


func test_clone_copies_everything():
	var t := Treasure.of_dots(5, 20)
	t.weightless = true
	t.stacked = true
	var c := t.clone()
	assert_not_same(c, t)
	assert_eq([c.dots, c.points, c.weightless, c.stacked], [5, 20, true, true])
