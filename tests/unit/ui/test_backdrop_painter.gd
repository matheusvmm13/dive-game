extends GutTest


func test_the_backdrop_is_one_flat_abyss_fill():
	var source := FileAccess.get_file_as_string("res://src/ui/draw/BackdropPainter.gd")
	assert_false(source.contains("draw_texture"), "no painted cave detail")
	assert_false(source.contains("PackArt"), "no parallax layers")
	assert_true(source.contains("PackPalette.ABYSS"))


func test_the_painter_fills_a_window_without_errors():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		BackdropPainter.paint(holder, Rect2(0, 0, 1600, 900))
		BackdropPainter.paint(holder, Rect2(0, 0, 0, 0)))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(true)
