class_name AtmospherePainter
extends RefCounted

## The water behind everything: a vertical gradient, slow light shafts that fade
## with depth, parallax rock and kelp silhouettes down both edges, marine snow, and
## a rippling surface line. Three motions only: shafts sway, kelp sways, snow drifts.

const SHAFTS := 3
const SILHOUETTE_PERIOD := 76.0
const PARALLAX := 0.35


static func paint(ci: CanvasItem, rect: Rect2, base: Color, depth_row: float, time: float) -> void:
	var top := base.lightened(0.14)
	var bottom := base.darkened(0.3)
	ci.draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	_shafts(ci, rect, depth_row, time)
	_silhouettes(ci, rect, base, depth_row, time)
	_snow(ci, rect, base, time)


## The rippling surface line at the top of row 0.
static func surface(ci: CanvasItem, y: float, width: float, time: float) -> void:
	for layer in 2:
		var points := PackedVector2Array()
		for x in range(0, int(width) + 6, 6):
			points.append(Vector2(x, y + layer * 3.0 + sin(x * 0.12 + time * (1.6 + layer * 0.7)) * 1.2))
		ci.draw_polyline(points, Color(1, 1, 1, 0.55 - layer * 0.25), 1.0)


static func _shafts(ci: CanvasItem, rect: Rect2, depth_row: float, time: float) -> void:
	var strength := clampf(1.0 - depth_row / 9.0, 0.0, 1.0)
	if strength <= 0.0:
		return
	for i in SHAFTS:
		var x := rect.position.x + 30.0 + i * 85.0 + sin(time * 0.35 + i * 1.7) * 12.0
		var reach := rect.size.y * 0.8
		ci.draw_polygon(
			PackedVector2Array([Vector2(x, rect.position.y), Vector2(x + 16, rect.position.y), Vector2(x + 16 + 46, rect.position.y + reach), Vector2(x + 10, rect.position.y + reach)]),
			PackedColorArray([Color(1, 1, 1, 0.09 * strength), Color(1, 1, 1, 0.09 * strength), Color(1, 1, 1, 0), Color(1, 1, 1, 0)]))


static func _silhouettes(ci: CanvasItem, rect: Rect2, base: Color, depth_row: float, time: float) -> void:
	var scroll := depth_row * UiMetrics.ROW_HEIGHT * PARALLAX
	var first := floori(scroll / SILHOUETTE_PERIOD) - 1
	var rock := base.darkened(0.55)
	rock.a = 0.85
	for k in range(first, first + 6):
		var y := rect.position.y + k * SILHOUETTE_PERIOD - scroll
		if y > rect.end.y or y + SILHOUETTE_PERIOD < rect.position.y:
			continue
		for side in 2:
			var seed_n := k * 2 + side
			var reach := 10.0 + UiKit.noise(seed_n) * 22.0
			var span := 34.0 + UiKit.noise(seed_n + 50) * 30.0
			var sign_x := 1.0 if side == 0 else -1.0
			var edge := rect.position.x if side == 0 else rect.end.x
			var points := PackedVector2Array([
				Vector2(edge, y), Vector2(edge + sign_x * reach, y + span * 0.35),
				Vector2(edge + sign_x * reach * 0.6, y + span * 0.7), Vector2(edge + sign_x * reach * 1.1, y + span), Vector2(edge, y + span)])
			for i in points.size():
				points[i].y = clampf(points[i].y, rect.position.y, rect.end.y)
			if points[0].y < points[4].y:
				ci.draw_colored_polygon(points, rock)
			var kelp_root_y := y + span
			if UiKit.noise(seed_n + 90) > 0.45 and kelp_root_y < rect.end.y and kelp_root_y > rect.position.y + 34.0:
				_kelp(ci, Vector2(edge + sign_x * (reach * 0.5), y + span), 16.0 + UiKit.noise(seed_n + 7) * 14.0, time + seed_n, base)


static func _kelp(ci: CanvasItem, root: Vector2, height: float, time: float, base: Color) -> void:
	var colour := base.darkened(0.35).lerp(Color("#1B7A5A"), 0.45)
	var points := PackedVector2Array()
	for i in 6:
		var t := i / 5.0
		points.append(root + Vector2(sin(time * 1.3 + t * 3.0) * 3.0 * t, -height * t))
	ci.draw_polyline(points, colour, 2.0)


static func _snow(ci: CanvasItem, rect: Rect2, base: Color, time: float) -> void:
	for i in 16:
		var x := fposmod(i * 71.3 + sin(time * 0.5 + i) * 4.0, rect.size.x)
		var y := fposmod(-time * (5.0 + i % 5 * 3.0) + i * 53.7, rect.size.y)
		ci.draw_circle(Vector2(rect.position.x + x, rect.position.y + y), 0.8 + i % 3 * 0.5, base.lightened(0.4) * Color(1, 1, 1, 0.35))
