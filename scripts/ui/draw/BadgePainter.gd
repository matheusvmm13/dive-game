class_name BadgePainter
extends RefCounted

## Draws a TileBadges.Badge as a silhouette about 12 px across, outlined in dark brass
## so it reads on any plate: dune, branching coral, vent cone, current chevrons,
## circle / diamond / triangle / square / star for relic tiers I to V, and a chest.

const OUTLINE := UiKit.BRASS_SHADOW
const RADIUS := 5.5


static func paint(ci: CanvasItem, badge: TileBadges.Badge, centre: Vector2, time: float = 0.0) -> void:
	match badge.shape:
		TileBadges.Shape.DUNE:
			_dune(ci, centre, badge.colour)
		TileBadges.Shape.BRANCH:
			_branches(ci, centre, badge.colour)
		TileBadges.Shape.CONE:
			_cone(ci, centre, badge.colour, time)
		TileBadges.Shape.CHEVRON_DOWN, TileBadges.Shape.CHEVRON_UP:
			_chevrons(ci, centre, badge.colour, badge.shape == TileBadges.Shape.CHEVRON_DOWN, badge.chevrons)
		TileBadges.Shape.CHEST:
			_chest(ci, centre, badge.colour)
		_:
			_tier(ci, centre, badge.shape, badge.colour)


static func _solid(ci: CanvasItem, centre: Vector2, points: PackedVector2Array, colour: Color) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for point in points:
		outer.append(centre + point * 1.3)
		inner.append(centre + point)
	ci.draw_colored_polygon(outer, OUTLINE)
	ci.draw_colored_polygon(inner, colour)


static func polygon(sides: int, radius: float, turn: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		var angle := turn - PI / 2.0 + i * TAU / sides
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


static func star_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + i * PI / 5.0
		points.append(Vector2(cos(angle), sin(angle)) * (radius if i % 2 == 0 else radius * 0.5))
	return points


static func _tier(ci: CanvasItem, centre: Vector2, shape: int, colour: Color) -> void:
	match shape:
		TileBadges.Shape.CIRCLE:
			ci.draw_circle(centre, RADIUS * 0.78 + 1.2, OUTLINE)
			ci.draw_circle(centre, RADIUS * 0.78, colour)
			ci.draw_circle(centre + Vector2(-1.2, -1.2), 1.1, colour.lightened(0.5))
		TileBadges.Shape.DIAMOND:
			_solid(ci, centre, polygon(4, RADIUS), colour)
		TileBadges.Shape.TRIANGLE:
			_solid(ci, centre + Vector2(0, 0.5), PackedVector2Array([Vector2(0, -5.5), Vector2(5.5, 4.5), Vector2(-5.5, 4.5)]), colour)
		TileBadges.Shape.SQUARE:
			_solid(ci, centre, PackedVector2Array([Vector2(-4.2, -4.2), Vector2(4.2, -4.2), Vector2(4.2, 4.2), Vector2(-4.2, 4.2)]), colour)
		_:
			_solid(ci, centre, star_points(RADIUS * 1.05), colour)


static func _dune(ci: CanvasItem, centre: Vector2, colour: Color) -> void:
	var hump := PackedVector2Array([Vector2(-6, 4), Vector2(-4, 0), Vector2(-1, -3), Vector2(2, -2), Vector2(5, 1), Vector2(6, 4)])
	_solid(ci, centre, hump, colour)
	ci.draw_line(centre + Vector2(-3, 2), centre + Vector2(1, -1), colour.darkened(0.3), 1.0)
	ci.draw_line(centre + Vector2(0, 3), centre + Vector2(4, 1), colour.darkened(0.3), 1.0)


static func _branches(ci: CanvasItem, centre: Vector2, colour: Color) -> void:
	var stems := [
		[Vector2(0, 5), Vector2(0, -5)],
		[Vector2(0, 1), Vector2(-4, -3)],
		[Vector2(0, -1), Vector2(4, -5)],
		[Vector2(0, 3), Vector2(4, 0)],
	]
	for stem in stems:
		ci.draw_line(centre + stem[0], centre + stem[1], OUTLINE, 4.0)
	for stem in stems:
		ci.draw_line(centre + stem[0], centre + stem[1], colour, 2.0)


static func _cone(ci: CanvasItem, centre: Vector2, colour: Color, time: float) -> void:
	_solid(ci, centre + Vector2(0, 1.5), PackedVector2Array([Vector2(-5.5, 4), Vector2(5.5, 4), Vector2(2, -3), Vector2(-2, -3)]), colour)
	ci.draw_rect(Rect2(centre + Vector2(-2, -3.5), Vector2(4, 2)), colour.lightened(0.45))
	var rise := fposmod(time * 0.9, 1.0)
	ci.draw_circle(centre + Vector2(sin(time * 5.0) * 1.2, -5.5 - rise * 2.0), 1.4, Color(1, 0.95, 0.8, 1.0 - rise * 0.7))


static func _chevrons(ci: CanvasItem, centre: Vector2, colour: Color, down: bool, count: int) -> void:
	var dy := 2.4 if down else -2.4
	var offsets := [0.0] if count < 2 else [-3.0, 3.0]
	for offset in offsets:
		var points := PackedVector2Array([centre + Vector2(-5, -dy + offset), centre + Vector2(0, dy + offset), centre + Vector2(5, -dy + offset)])
		ci.draw_polyline(points, OUTLINE, 5.0)
	for offset in offsets:
		var points := PackedVector2Array([centre + Vector2(-5, -dy + offset), centre + Vector2(0, dy + offset), centre + Vector2(5, -dy + offset)])
		ci.draw_polyline(points, colour, 2.5)


static func _chest(ci: CanvasItem, centre: Vector2, colour: Color) -> void:
	ci.draw_rect(Rect2(centre + Vector2(-7, -5), Vector2(14, 11)), OUTLINE)
	ci.draw_rect(Rect2(centre + Vector2(-6, -4), Vector2(12, 4)), colour)
	ci.draw_rect(Rect2(centre + Vector2(-6, 0), Vector2(12, 5)), colour.darkened(0.35))
	ci.draw_rect(Rect2(centre + Vector2(-1, -1), Vector2(2, 3)), OUTLINE)
