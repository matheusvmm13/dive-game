extends GutTest


func test_zone_centres_use_the_gdd_palette():
	assert_eq(DepthPalette.background(3), Color("#0EA5E9"), "Sunlit Turquoise")
	assert_eq(DepthPalette.background(9), Color("#1E3A8A"), "Twilight Indigo")
	assert_eq(DepthPalette.background(15), Color("#1E1B4B"), "Midnight Violet")
	assert_eq(DepthPalette.background(21), Color("#090D1F"), "Bioluminescent Abyss")


func test_the_submarine_and_depths_beyond_the_trench_clamp_to_the_ends():
	assert_eq(DepthPalette.background(0), DepthPalette.background(3))
	assert_eq(DepthPalette.background(-4), DepthPalette.background(3))
	assert_eq(DepthPalette.background(40), DepthPalette.background(21))


func test_colours_blend_smoothly_between_zone_centres():
	assert_eq(DepthPalette.background(6), Color("#0EA5E9").lerp(Color("#1E3A8A"), 0.5))
	assert_eq(DepthPalette.background(12), Color("#1E3A8A").lerp(Color("#1E1B4B"), 0.5))


func test_the_trench_only_gets_darker_with_depth():
	var previous := 2.0
	for depth in range(0, 26):
		var luminance := DepthPalette.background(depth).get_luminance()
		assert_true(luminance <= previous + 0.0001, "depth %d is not brighter than the one above" % depth)
		previous = luminance


func test_accents_go_from_teal_to_cyan_to_amber():
	assert_eq(DepthPalette.accent(3), Color("#2DD4BF"))
	assert_eq(DepthPalette.accent(9), DepthPalette.accent(15), "zones 2 and 3 share cyan")
	assert_ne(DepthPalette.accent(9), DepthPalette.accent(3))
	assert_eq(DepthPalette.accent(21), Color("#FBBF24"), "the abyss glows amber")
