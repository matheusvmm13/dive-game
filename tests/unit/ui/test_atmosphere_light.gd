extends GutTest


func test_the_surface_water_is_cerulean():
	assert_true(AtmospherePainter.deep_tint(0.0).is_equal_approx(PackPalette.SURFACE))
	assert_true(AtmospherePainter.deep_tint(-3.0).is_equal_approx(PackPalette.SURFACE))


func test_the_water_passes_through_deep_teal_blue_on_the_way_down():
	assert_true(AtmospherePainter.deep_tint(8.0).is_equal_approx(PackPalette.DEEP))


func test_the_deepest_water_is_nearly_black_blue():
	assert_true(AtmospherePainter.deep_tint(16.0).is_equal_approx(PackPalette.ABYSS))
	assert_true(AtmospherePainter.deep_tint(40.0).is_equal_approx(PackPalette.ABYSS))


func test_the_water_only_gets_darker_with_depth():
	var previous := 2.0
	for step in range(0, 21):
		var luminance := AtmospherePainter.deep_tint(float(step)).get_luminance()
		assert_lte(luminance, previous + 0.0001, "row %d" % step)
		previous = luminance


func test_the_diver_spotlight_grows_with_depth_and_never_disappears():
	assert_gt(AtmospherePainter.spot_strength(0.0), 0.0)
	assert_gt(AtmospherePainter.spot_strength(16.0), AtmospherePainter.spot_strength(0.0))
	assert_eq(AtmospherePainter.spot_strength(40.0), AtmospherePainter.spot_strength(16.0))


func test_the_painter_still_draws_at_every_depth_without_errors():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		for row in [0.0, 4.0, 9.0, 17.0, 30.0]:
			AtmospherePainter.paint(holder, UiMetrics.TRENCH, DepthPalette.background(roundi(row)), row, 1.5)
			AtmospherePainter.spotlight(holder, UiMetrics.TRENCH, Vector2(24, 100), row))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())


func test_the_pack_backdrop_gets_stronger_with_depth():
	assert_gt(AtmospherePainter.backdrop_alpha(16.0), AtmospherePainter.backdrop_alpha(0.0))
	assert_gt(AtmospherePainter.backdrop_alpha(0.0), 0.0)
	assert_lte(AtmospherePainter.backdrop_alpha(40.0), 1.0)


func test_ruins_only_show_in_the_deep():
	assert_eq(AtmospherePainter.ruin_alpha(2.0), 0.0)
	assert_gt(AtmospherePainter.ruin_alpha(10.0), 0.0)


func test_no_enemy_or_fish_sprites_are_loaded_or_drawn():
	for name in PackArt.names():
		assert_false(name.begins_with("fish") or name.begins_with("enemy"), name)
		assert_false(PackArt.SHEETS[name][0].contains("enemies"), "%s is not from an enemies folder" % name)
	assert_false(PackArt.has("fish"))


func test_the_abyss_takes_over_from_the_shallow_cave_layers_with_depth():
	assert_eq(AtmospherePainter.abyss_weight(0.0), 0.0)
	assert_eq(AtmospherePainter.abyss_weight(6.0), 0.0)
	assert_between(AtmospherePainter.abyss_weight(10.0), 0.01, 0.99)
	assert_eq(AtmospherePainter.abyss_weight(14.0), 1.0)
	assert_eq(AtmospherePainter.abyss_weight(40.0), 1.0)


func test_the_seabed_sits_on_the_trench_floor_and_is_hidden_when_the_floor_is_far_below():
	var floor_y := 220.0
	var seabed := AtmospherePainter.seabed_origin(floor_y)
	assert_eq(seabed.y, floor_y - (192.0 - AtmospherePainter.SEABED_GROUND))
	assert_true(AtmospherePainter.seabed_visible(floor_y, UiMetrics.TRENCH))
	assert_false(AtmospherePainter.seabed_visible(900.0, UiMetrics.TRENCH))
	assert_false(AtmospherePainter.seabed_visible(INF, UiMetrics.TRENCH))
