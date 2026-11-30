extends GutTest

# GDD §3 tier table: weight and per-turn O2 penalty by dot tier.
func test_tier_stats_match_the_gdd_table():
	var expected := {
		1: {"weight": 1, "o2_penalty": 1},
		2: {"weight": 1, "o2_penalty": 1},
		3: {"weight": 1, "o2_penalty": 2},
		4: {"weight": 2, "o2_penalty": 2},
	}
	for tier in expected:
		var t := Treasure.of_tier(tier, Treasure.POINT_RANGES[tier].x)
		assert_eq(t.tier, tier)
		assert_eq(t.weight, expected[tier].weight, "tier %d weight" % tier)
		assert_eq(t.o2_penalty, expected[tier].o2_penalty, "tier %d o2" % tier)


func test_point_ranges_match_the_gdd_table():
	assert_eq(Treasure.POINT_RANGES[1], Vector2i(2, 5))
	assert_eq(Treasure.POINT_RANGES[2], Vector2i(6, 10))
	assert_eq(Treasure.POINT_RANGES[3], Vector2i(11, 16))
	assert_eq(Treasure.POINT_RANGES[4], Vector2i(18, 26))
