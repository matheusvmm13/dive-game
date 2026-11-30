extends GutTest


func test_zone_centres_use_the_gdd_palette():
	assert_eq(DepthPalette.background(2), Color("#0EA5E9"), "Sunlit Turquoise")
	assert_eq(DepthPalette.background(7), Color("#1E3A8A"), "Twilight Indigo")
	assert_eq(DepthPalette.background(12), Color("#1E1B4B"), "Midnight Violet")
	assert_eq(DepthPalette.background(17), Color("#090D1F"), "Bioluminescent Abyss")


func test_the_submarine_and_depths_beyond_the_trench_clamp_to_the_ends():
	assert_eq(DepthPalette.background(0), DepthPalette.background(2))
	assert_eq(DepthPalette.background(-4), DepthPalette.background(2))
	assert_eq(DepthPalette.background(40), DepthPalette.background(17))


func test_colours_blend_smoothly_between_zone_centres():
	assert_eq(DepthPalette.background(4), Color("#0EA5E9").lerp(Color("#1E3A8A"), 0.4))
	assert_eq(DepthPalette.background(9), Color("#1E3A8A").lerp(Color("#1E1B4B"), 0.4))


func test_the_trench_only_gets_darker_with_depth():
	var previous := 2.0
	for depth in range(0, 26):
		var luminance := DepthPalette.background(depth).get_luminance()
		assert_true(luminance <= previous + 0.0001, "depth %d is not brighter than the one above" % depth)
		previous = luminance


func test_accents_go_from_teal_to_cyan_to_amber():
	assert_eq(DepthPalette.accent(3), Color("#2DD4BF"))
	assert_eq(DepthPalette.accent(0), Color("#2DD4BF"))
	assert_eq(DepthPalette.accent(4), Color("#2DD4BF"), "the shallows end at depth 4")
	assert_eq(DepthPalette.accent(5), Color("#22D3EE"))
	assert_eq(DepthPalette.accent(16), Color("#22D3EE"), "the deep is still cyan")
	assert_eq(DepthPalette.accent(17), Color("#FBBF24"), "the abyss floor glows amber")
