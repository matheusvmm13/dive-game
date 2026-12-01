extends GutTest


func test_the_surface_water_is_the_pack_water_blue_not_a_bright_sky():
	assert_true(AtmospherePainter.deep_tint(0.0).is_equal_approx(PackPalette.WATER))
	assert_true(AtmospherePainter.deep_tint(-3.0).is_equal_approx(PackPalette.WATER))
	assert_lt(AtmospherePainter.deep_tint(0.0).get_luminance(), PackPalette.SURFACE.get_luminance())


func test_the_water_passes_through_deep_teal_blue_on_the_way_down():
	assert_true(AtmospherePainter.deep_tint(AtmospherePainter.DEEPEN_ROWS / 2.0).is_equal_approx(PackPalette.DEEP))


func test_the_deepest_water_is_nearly_black_blue():
	assert_true(AtmospherePainter.deep_tint(AtmospherePainter.DEEPEN_ROWS).is_equal_approx(PackPalette.ABYSS))
	assert_true(AtmospherePainter.deep_tint(40.0).is_equal_approx(PackPalette.ABYSS))


func test_the_water_only_gets_darker_with_depth():
	var previous := 2.0
	for step in range(0, 21):
		var luminance := AtmospherePainter.deep_tint(float(step)).get_luminance()
		assert_lte(luminance, previous + 0.0001, "row %d" % step)
		previous = luminance


func test_the_painter_still_draws_at_every_depth_without_errors():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		for row in [0.0, 4.0, 9.0, 17.0, 30.0]:
			AtmospherePainter.paint(holder, UiMetrics.STAGE, DepthPalette.background(roundi(row)), row, 1.5, 200.0)
			AtmospherePainter.surface(holder, 4.0, 270.0, 1.0))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())


func test_the_well_is_a_flat_gradient_with_no_busy_effects():
	var source := FileAccess.get_file_as_string("res://src/ui/draw/AtmospherePainter.gd")
	for busy in ["_shafts", "_dust", "_bubbles", "_silhouettes", "_plants", "_ruins", "spotlight"]:
		assert_false(source.contains("static func " + busy), "%s is gone" % busy)
	assert_lte(AtmospherePainter.LAYER_ALPHA, 0.35, "the cave layer stays faint")


func test_no_enemy_or_fish_sprites_are_loaded_or_drawn():
	for name in PackArt.names():
		assert_false(name.begins_with("fish") or name.begins_with("enemy"), name)
		assert_false(PackArt.SHEETS[name][0].contains("enemies"), "%s is not from an enemies folder" % name)
	assert_false(PackArt.has("fish"))


func test_the_abyss_takes_over_from_the_shallow_cave_layers_with_depth():
	assert_eq(AtmospherePainter.abyss_weight(0.0), 0.0)
	assert_eq(AtmospherePainter.abyss_weight(4.0), 0.0)
	assert_between(AtmospherePainter.abyss_weight(8.0), 0.01, 0.99)
	assert_eq(AtmospherePainter.abyss_weight(12.0), 1.0)
	assert_eq(AtmospherePainter.abyss_weight(40.0), 1.0)


func test_the_seabed_sits_on_the_trench_floor_and_is_hidden_when_the_floor_is_far_below():
	var floor_y := 220.0
	var seabed := AtmospherePainter.seabed_origin(floor_y)
	assert_eq(seabed.y, floor_y - (192.0 - AtmospherePainter.SEABED_GROUND))
	assert_true(AtmospherePainter.seabed_visible(floor_y, UiMetrics.STAGE))
	assert_false(AtmospherePainter.seabed_visible(900.0, UiMetrics.STAGE))
	assert_false(AtmospherePainter.seabed_visible(INF, UiMetrics.STAGE))
