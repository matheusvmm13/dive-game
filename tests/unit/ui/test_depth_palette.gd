extends GutTest


func test_zone_centres_come_from_the_pack_palette():
	assert_eq(DepthPalette.background(2), PackPalette.SURFACE, "sunlit")
	assert_eq(DepthPalette.background(7), PackPalette.WATER, "twilight")
	assert_eq(DepthPalette.background(12), PackPalette.DEEP, "midnight")
	assert_eq(DepthPalette.background(17), PackPalette.ABYSS, "abyss")


func test_the_submarine_and_depths_beyond_the_trench_clamp_to_the_ends():
	assert_eq(DepthPalette.background(0), DepthPalette.background(2))
	assert_eq(DepthPalette.background(-4), DepthPalette.background(2))
	assert_eq(DepthPalette.background(40), DepthPalette.background(17))


func test_colours_blend_smoothly_between_zone_centres():
	assert_eq(DepthPalette.background(4), PackPalette.SURFACE.lerp(PackPalette.WATER, 0.4))
	assert_eq(DepthPalette.background(9), PackPalette.WATER.lerp(PackPalette.DEEP, 0.4))


func test_the_trench_only_gets_darker_with_depth():
	var previous := 2.0
	for depth in range(0, 26):
		var luminance := DepthPalette.background(depth).get_luminance()
		assert_true(luminance <= previous + 0.0001, "depth %d is not brighter than the one above" % depth)
		previous = luminance


func test_accents_go_from_teal_to_cyan_to_amber():
	assert_eq(DepthPalette.accent(3), PackPalette.FOAM)
	assert_eq(DepthPalette.accent(0), PackPalette.FOAM)
	assert_eq(DepthPalette.accent(4), PackPalette.FOAM, "the shallows end at depth 4")
	assert_eq(DepthPalette.accent(5), PackPalette.ACCENT)
	assert_eq(DepthPalette.accent(16), PackPalette.ACCENT, "the deep is still cyan")
	assert_eq(DepthPalette.accent(17), PackPalette.GOLD, "the abyss floor glows amber")
