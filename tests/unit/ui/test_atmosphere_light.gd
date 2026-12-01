extends GutTest


func test_the_surface_water_is_cerulean():
	assert_true(AtmospherePainter.deep_tint(0.0).is_equal_approx(Color("#1ca3ec")))
	assert_true(AtmospherePainter.deep_tint(-3.0).is_equal_approx(Color("#1ca3ec")))


func test_the_water_passes_through_deep_teal_blue_on_the_way_down():
	assert_true(AtmospherePainter.deep_tint(8.0).is_equal_approx(Color("#0a2e46")))


func test_the_deepest_water_is_nearly_black_blue():
	assert_true(AtmospherePainter.deep_tint(16.0).is_equal_approx(Color("#040b14")))
	assert_true(AtmospherePainter.deep_tint(40.0).is_equal_approx(Color("#040b14")))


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
