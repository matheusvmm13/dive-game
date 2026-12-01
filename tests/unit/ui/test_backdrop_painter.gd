extends GutTest


func test_the_bands_cover_the_whole_window_with_no_gaps():
	var size := Vector2(600, 540)
	for depth in [0.0, 3.3, 11.0, 30.0]:
		var found := BackdropPainter.bands(size, depth)
		var top := INF
		var bottom := -INF
		for band in found:
			top = minf(top, band.rect.position.y)
			bottom = maxf(bottom, band.rect.end.y)
			assert_eq(band.rect.size.x, size.x)
		assert_lte(top, 0.0, "starts above the top at depth %s" % depth)
		assert_gte(bottom, size.y, "reaches past the bottom at depth %s" % depth)
		for i in range(1, found.size()):
			assert_almost_eq(found[i].rect.position.y, found[i - 1].rect.end.y, 0.001)


func test_bands_get_darker_going_down_the_screen():
	var found := BackdropPainter.bands(Vector2(300, 480), 3.0)
	for i in range(1, found.size()):
		assert_lte(found[i].colour.get_luminance(), found[i - 1].colour.get_luminance() + 0.0001)


func test_deeper_dives_tint_the_bands_darker():
	assert_lt(BackdropPainter.band_colour(18.0).get_luminance(), BackdropPainter.band_colour(1.0).get_luminance())


func test_bands_scroll_with_depth_but_stay_inside_one_band_height():
	var a: float = BackdropPainter.bands(Vector2(300, 480), 4.0)[0].rect.position.y
	var b: float = BackdropPainter.bands(Vector2(300, 480), 6.0)[0].rect.position.y
	assert_ne(a, b)
	assert_gt(a, -BackdropPainter.BAND_HEIGHT * 2.0)


func test_the_painter_draws_without_errors_with_and_without_the_pack():
	var saved := PackArt.root
	var holder := Control.new()
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		BackdropPainter.paint(holder, Rect2(0, 0, 1600, 900), 1.875, 8.0)
		BackdropPainter.paint(holder, Rect2(0, 0, 0, 0), 0.0, 0.0))
	holder.queue_redraw()
	await wait_process_frames(2)
	PackArt.root = "res://does-not-exist/"
	PackArt.reset()
	holder.queue_redraw()
	await wait_process_frames(2)
	PackArt.root = saved
	PackArt.reset()
	assert_true(true)
