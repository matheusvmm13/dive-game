class_name SpotlightMask
extends RefCounted

## The dimmed part of a spotlight: the canvas minus the holes, as non-overlapping
## rectangles. Pure geometry, so the overlay can be tested without a scene.


static func dim_rects(canvas: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var clipped: Array[Rect2] = []
	for hole in holes:
		var inside := canvas.intersection(hole)
		if inside.has_area():
			clipped.append(inside)
	var edges: Array[float] = [canvas.position.y, canvas.end.y]
	for hole in clipped:
		edges.append(hole.position.y)
		edges.append(hole.end.y)
	edges.sort()

	var rects: Array[Rect2] = []
	for i in edges.size() - 1:
		var top := edges[i]
		var bottom := edges[i + 1]
		if bottom <= top:
			continue
		var spans := _hole_spans(clipped, top, bottom)
		var cursor := canvas.position.x
		for span in spans:
			if span.x > cursor:
				rects.append(Rect2(cursor, top, span.x - cursor, bottom - top))
			cursor = maxf(cursor, span.y)
		if cursor < canvas.end.x:
			rects.append(Rect2(cursor, top, canvas.end.x - cursor, bottom - top))
	return rects


## Sorted [left, right] pairs of the holes crossing the band `top`..`bottom`.
static func _hole_spans(holes: Array[Rect2], top: float, bottom: float) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	for hole in holes:
		if hole.position.y < bottom and hole.end.y > top:
			spans.append(Vector2(hole.position.x, hole.end.x))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return spans
