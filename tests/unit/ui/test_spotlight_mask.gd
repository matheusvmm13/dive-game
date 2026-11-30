extends GutTest

const CANVAS := Rect2(0, 0, 270, 480)


func _area(rects: Array[Rect2]) -> float:
	var total := 0.0
	for rect in rects:
		total += rect.get_area()
	return total


func _covered(rects: Array[Rect2], point: Vector2) -> bool:
	for rect in rects:
		if rect.has_point(point):
			return true
	return false


func test_without_a_hole_the_whole_canvas_is_dimmed():
	var rects := SpotlightMask.dim_rects(CANVAS, [] as Array[Rect2])
	assert_eq(_area(rects), CANVAS.get_area())


func test_a_hole_is_left_clear_and_everything_else_is_dimmed():
	var hole := Rect2(100, 200, 50, 40)
	var rects := SpotlightMask.dim_rects(CANVAS, [hole] as Array[Rect2])
	assert_eq(_area(rects), CANVAS.get_area() - hole.get_area())
	assert_false(_covered(rects, hole.get_center()))
	assert_true(_covered(rects, Vector2(5, 5)))
	assert_true(_covered(rects, Vector2(260, 470)))


func test_two_holes_are_both_clear():
	var holes: Array[Rect2] = [Rect2(8, 20, 254, 14), Rect2(110, 388, 50, 90)]
	var rects := SpotlightMask.dim_rects(CANVAS, holes)
	assert_eq(_area(rects), CANVAS.get_area() - holes[0].get_area() - holes[1].get_area())
	for hole in holes:
		assert_false(_covered(rects, hole.get_center()))
		assert_false(_covered(rects, hole.position + Vector2(0.5, 0.5)))


func test_overlapping_holes_are_not_double_counted():
	var holes: Array[Rect2] = [Rect2(50, 50, 100, 100), Rect2(100, 100, 100, 100)]
	var rects := SpotlightMask.dim_rects(CANVAS, holes)
	var union := 100.0 * 100.0 * 2 - 50.0 * 50.0
	assert_almost_eq(_area(rects), CANVAS.get_area() - union, 0.01)


func test_a_hole_hanging_off_the_canvas_is_clipped():
	var rects := SpotlightMask.dim_rects(CANVAS, [Rect2(-20, -20, 60, 60)] as Array[Rect2])
	assert_eq(_area(rects), CANVAS.get_area() - 40.0 * 40.0)
	assert_false(_covered(rects, Vector2(10, 10)))


func test_no_dim_rectangle_overlaps_another():
	var holes: Array[Rect2] = [Rect2(20, 20, 40, 40), Rect2(120, 30, 40, 200), Rect2(30, 300, 200, 30)]
	var rects := SpotlightMask.dim_rects(CANVAS, holes)
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "%s vs %s" % [rects[i], rects[j]])


func test_a_hole_inside_another_hole_changes_nothing():
	var outer := Rect2(50, 100, 120, 60)
	var inner := Rect2(70, 110, 20, 20)
	var rects := SpotlightMask.dim_rects(CANVAS, [outer, inner] as Array[Rect2])
	assert_eq(_area(rects), CANVAS.get_area() - outer.get_area())
	assert_false(_covered(rects, inner.get_center()))
	assert_false(_covered(rects, Vector2(130, 130)))
