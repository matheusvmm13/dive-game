class_name AtmospherePainter
extends RefCounted

## The water behind everything, kept quiet and dark like Downwell's well: a flat vertical
## gradient from pack water through deep water to the abyss, one slow pack cave layer
## (the teal midground in the shallows, the violet cave wall in the deep) at low strength,
## the seabed on the trench floor and a rippling surface line. No light shafts, dust,
## bubbles or silhouettes: the tiles and the diver are the only bright things.

const WATER_SURFACE := PackPalette.WATER
const WATER_DEEP := PackPalette.DEEP
const WATER_ABYSS := PackPalette.ABYSS
## Rows over which the water goes from surface to deep (half way) to abyss (full).
const DEEPEN_ROWS := 12.0
const PARALLAX := 0.35
## How strongly the cave layers show, at most.
const LAYER_ALPHA := 0.32
## Height of the seabed art and how much of its bottom is solid ground.
const SEABED_HEIGHT := 192.0
const SEABED_GROUND := 60.0


## The water colour at a row: pack water at the surface, deep water half way, abyss below.
static func deep_tint(row: float) -> Color:
	var t := clampf(row / DEEPEN_ROWS, 0.0, 1.0)
	if t <= 0.5:
		return WATER_SURFACE.lerp(WATER_DEEP, t * 2.0)
	return WATER_DEEP.lerp(WATER_ABYSS, (t - 0.5) * 2.0)


## 0 in the shallow water, 1 from row 12 down: how far the violet cave wall has taken over
## from the teal midground.
static func abyss_weight(row: float) -> float:
	return clampf((row - 4.0) / 8.0, 0.0, 1.0)


## Top-left of the seabed art so its solid ground starts at the trench floor.
static func seabed_origin(floor_y: float) -> Vector2:
	return Vector2(0.0, floor_y - (SEABED_HEIGHT - SEABED_GROUND))


static func seabed_visible(floor_y: float, rect: Rect2) -> bool:
	return is_finite(floor_y) and seabed_origin(floor_y).y < rect.end.y and floor_y > rect.position.y


## `dest` clipped to `clip`, with the matching part of `src` (same offset, same size);
## empty when nothing is left. Painters draw sheet regions this way so art never spills
## out of the trench over the rails or the tray.
static func clip_region(dest: Rect2, clip: Rect2, src: Rect2) -> Array[Rect2]:
	var inside := dest.intersection(clip)
	if inside.size.x <= 0.0 or inside.size.y <= 0.0:
		return []
	return [inside, Rect2(src.position + (inside.position - dest.position), inside.size)]


static func paint(ci: CanvasItem, rect: Rect2, base: Color, depth_row: float, _time: float, floor_y: float = INF) -> void:
	var top := deep_tint(depth_row).lerp(base, 0.15)
	var bottom := deep_tint(depth_row + 8.0)
	ci.draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	if PackArt.has("midground"):
		_cave(ci, rect, depth_row)
		_seabed(ci, rect, depth_row, floor_y)


## The rippling surface line at the top of row 0.
static func surface(ci: CanvasItem, y: float, width: float, time: float) -> void:
	var points := PackedVector2Array()
	for x in range(0, int(width) + 6, 6):
		points.append(Vector2(x, y + sin(x * 0.12 + time * 1.6) * 1.2))
	ci.draw_polyline(points, Color(1, 1, 1, 0.4), 1.0)


static func blit_region(ci: CanvasItem, tex: Texture2D, src: Rect2, pos: Vector2, clip: Rect2, tint: Color) -> void:
	var parts := clip_region(Rect2(pos.round(), src.size), clip, src)
	if not parts.is_empty():
		ci.draw_texture_rect_region(tex, parts[0], parts[1], tint)


## One cave layer from the pack at low strength, scrolling slower than the trench: the
## teal midground in the shallows, crossfading to the violet cave wall in the deep.
static func _cave(ci: CanvasItem, rect: Rect2, depth_row: float) -> void:
	var weight := abyss_weight(depth_row)
	var mid := PackArt.texture("midground")
	if mid != null and weight < 1.0:
		var scroll := clampf(depth_row * UiMetrics.ROW_HEIGHT * PARALLAX, 0.0, mid.get_height() - rect.size.y)
		blit_region(ci, mid, Rect2(Vector2.ZERO, mid.get_size()), Vector2(rect.position.x, rect.position.y - scroll), rect, Color(1, 1, 1, LAYER_ALPHA * (1.0 - weight)))
	var back := PackArt.texture("grotto_back")
	if back != null and weight > 0.0:
		var scroll := fposmod(depth_row * UiMetrics.ROW_HEIGHT * 0.2, back.get_height())
		for tile in 2:
			blit_region(ci, back, Rect2(Vector2.ZERO, back.get_size()), Vector2(rect.position.x - 17.0, rect.position.y - scroll + tile * back.get_height()), rect, Color(1, 1, 1, LAYER_ALPHA * weight))


## The Underwater Fantasy seabed (statue, kelp, rocks and sand) resting on the trench floor.
static func _seabed(ci: CanvasItem, rect: Rect2, depth_row: float, floor_y: float) -> void:
	var tex := PackArt.texture("seabed")
	if tex == null or not seabed_visible(floor_y, rect):
		return
	var shade := lerpf(0.7, 0.4, clampf(depth_row / DEEPEN_ROWS, 0.0, 1.0))
	var origin := seabed_origin(floor_y)
	blit_region(ci, tex, Rect2(Vector2(120, 0), Vector2(rect.size.x, tex.get_height())), Vector2(rect.position.x, origin.y), rect, Color(shade, shade, shade, 0.9))
