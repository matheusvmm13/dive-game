class_name AtmospherePainter
extends RefCounted

## The water behind everything: a vertical gradient that deepens from pack surface blue through
## deep water to the abyss, slow light shafts that fade with depth, parallax rock and kelp
## silhouettes down both edges, sparse pixel dust and bubbles, a rippling surface line and a
## soft spotlight round the diver. Motions stay few: shafts sway, kelp sways, dust drifts.

const SHAFTS := 3
const SILHOUETTE_PERIOD := 76.0
const PARALLAX := 0.35

const WATER_SURFACE := PackPalette.SURFACE
const WATER_DEEP := PackPalette.DEEP
const WATER_ABYSS := PackPalette.ABYSS
## Rows over which the water goes cerulean to deep (half way) to abyss (full).
const DEEPEN_ROWS := 16.0
const SPOT_RADIUS := 46.0
## Height of the seabed art and how much of its bottom is solid ground.
const SEABED_HEIGHT := 192.0
const SEABED_GROUND := 60.0


## The water colour at a row: cerulean at the surface, `#0a2e46` half way, `#040b14` below.
static func deep_tint(row: float) -> Color:
	var t := clampf(row / DEEPEN_ROWS, 0.0, 1.0)
	if t <= 0.5:
		return WATER_SURFACE.lerp(WATER_DEEP, t * 2.0)
	return WATER_DEEP.lerp(WATER_ABYSS, (t - 0.5) * 2.0)


## How strong the diver's light pool is: a little in the shallows, more in the dark.
static func spot_strength(row: float) -> float:
	return lerpf(0.05, 0.16, clampf(row / DEEPEN_ROWS, 0.0, 1.0))


## How strongly the pack's cave layers show: faint in the sunlit shallows, solid deep down.
static func backdrop_alpha(row: float) -> float:
	return lerpf(0.3, 0.85, clampf(row / DEEPEN_ROWS, 0.0, 1.0))


## 0 in the sunlit and twilight water, 1 from row 14 down: how far the purple ruin caverns
## of Super Grotto Escape have taken over from the green caves of the shallows.
static func abyss_weight(row: float) -> float:
	return clampf((row - 6.0) / 8.0, 0.0, 1.0)


## Top-left of the seabed art so its solid ground starts at the trench floor.
static func seabed_origin(floor_y: float) -> Vector2:
	return Vector2(0.0, floor_y - (SEABED_HEIGHT - SEABED_GROUND))


static func seabed_visible(floor_y: float, rect: Rect2) -> bool:
	return is_finite(floor_y) and seabed_origin(floor_y).y < rect.end.y and floor_y > rect.position.y


## Ancient ruins only loom out of the dark below the shallows.
static func ruin_alpha(row: float) -> float:
	return clampf((row - 5.0) / 8.0, 0.0, 1.0) * 0.55


## `dest` clipped to `clip`, with the matching part of `src` (same offset, same size);
## empty when nothing is left. Painters draw sheet regions this way so art never spills
## out of the trench over the HUD or the tray.
static func clip_region(dest: Rect2, clip: Rect2, src: Rect2) -> Array[Rect2]:
	var inside := dest.intersection(clip)
	if inside.size.x <= 0.0 or inside.size.y <= 0.0:
		return []
	return [inside, Rect2(src.position + (inside.position - dest.position), inside.size)]


## Where ambient fish `index` is at `time` seconds: a steady crossing, bobbing a little.
static func fish_position(index: int, time: float, rect: Rect2) -> Vector2:
	var speed := 5.0 + index * 3.0
	var span := rect.size.x + 120.0
	var travel := fposmod(time * speed + index * 97.0, span)
	var going_right := index % 2 == 0
	var x := rect.position.x - 60.0 + (travel if going_right else span - travel)
	var lane := 0.22 + 0.27 * index
	var y := rect.position.y + rect.size.y * lane + sin(time * 0.8 + index * 2.0) * 4.0
	return Vector2(x, y)


static func paint(ci: CanvasItem, rect: Rect2, base: Color, depth_row: float, time: float, floor_y: float = INF) -> void:
	var top := base.lerp(deep_tint(depth_row), 0.5).lightened(0.1)
	var bottom := base.lerp(deep_tint(depth_row + 8.0), 0.6).darkened(0.25)
	ci.draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	_backdrop(ci, rect, depth_row)
	_shafts(ci, rect, depth_row, time)
	if PackArt.has("midground"):
		_midground(ci, rect, depth_row)
		_grotto(ci, rect, depth_row)
		_seabed(ci, rect, depth_row, floor_y)
		_ruins(ci, rect, depth_row)
		_plants(ci, rect, base, depth_row, time)
		_fish(ci, rect, base, time)
	else:
		_silhouettes(ci, rect, base, depth_row, time)
	_dust(ci, rect, base, time)
	_bubbles(ci, rect, base, time)


## A soft pool of light round `centre`, drawn over the tiles and under the diver.
static func spotlight(ci: CanvasItem, rect: Rect2, centre: Vector2, depth_row: float) -> void:
	var strength := spot_strength(depth_row)
	for ring in 4:
		var radius := SPOT_RADIUS * (1.0 - ring * 0.22)
		var inside := Rect2(centre - Vector2(radius, radius), Vector2(radius, radius) * 2.0).intersection(rect)
		if inside.size.x <= 0.0 or inside.size.y <= 0.0:
			continue
		ci.draw_circle(centre.round(), radius, Color(1, 0.96, 0.78, strength * 0.5), true)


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


## Sparse pixel dust: single bright pixels that drift up and sway, never round blobs.
static func _dust(ci: CanvasItem, rect: Rect2, base: Color, time: float) -> void:
	var colour := base.lightened(0.45)
	for i in 14:
		var x := floorf(fposmod(i * 71.3 + sin(time * 0.5 + i) * 4.0, rect.size.x))
		var y := floorf(fposmod(-time * (5.0 + i % 5 * 3.0) + i * 53.7, rect.size.y))
		var size := 2.0 if i % 5 == 0 else 1.0
		ci.draw_rect(Rect2(rect.position + Vector2(x, y), Vector2(size, size)), Color(colour, 0.5 if size == 1.0 else 0.35))


## A few little hollow pixel bubbles rising on their own lines.
static func _bubbles(ci: CanvasItem, rect: Rect2, base: Color, time: float) -> void:
	var colour := base.lightened(0.6)
	for i in 4:
		var rise := fposmod(time * (9.0 + i * 3.0) + i * 61.0, rect.size.y)
		var at := Vector2(rect.position.x + floorf(30.0 + i * 61.0 + sin(time * 1.3 + i * 2.0) * 3.0), rect.end.y - floorf(rise))
		ci.draw_rect(Rect2(at, Vector2(3, 3)), Color(colour, 0.45), false, 1.0)


static func blit_region(ci: CanvasItem, tex: Texture2D, src: Rect2, pos: Vector2, clip: Rect2, tint: Color) -> void:
	var parts := clip_region(Rect2(pos.round(), src.size), clip, src)
	if not parts.is_empty():
		ci.draw_texture_rect_region(tex, parts[0], parts[1], tint)


## The pack's glowing crystal layer, faint and slow, tiled upwards so it never runs out.
static func _backdrop(ci: CanvasItem, rect: Rect2, depth_row: float) -> void:
	var tex := PackArt.texture("background")
	if tex == null:
		return
	var scroll := fposmod(depth_row * UiMetrics.ROW_HEIGHT * 0.12, tex.get_height())
	var tint := Color(0.75, 0.9, 1.0, 0.16 * backdrop_alpha(depth_row) * (1.0 - abyss_weight(depth_row)))
	for tile in 2:
		blit_region(ci, tex, Rect2(Vector2.ZERO, tex.get_size()), Vector2(rect.position.x - 9.0, rect.position.y - scroll + tile * tex.get_height()), rect, tint)


## The cave wall layer from the pack, scrolling a little slower than the trench.
static func _midground(ci: CanvasItem, rect: Rect2, depth_row: float) -> void:
	var tex := PackArt.texture("midground")
	var scroll := clampf(depth_row * UiMetrics.ROW_HEIGHT * PARALLAX, 0.0, tex.get_height() - rect.size.y)
	var shade := clampf(depth_row / DEEPEN_ROWS, 0.0, 1.0)
	var tint := Color(lerpf(0.8, 0.55, shade), lerpf(0.95, 0.75, shade), lerpf(1.0, 0.85, shade), backdrop_alpha(depth_row) * 0.75 * (1.0 - 0.7 * abyss_weight(depth_row)))
	blit_region(ci, tex, Rect2(Vector2.ZERO, tex.get_size()), Vector2(rect.position.x, rect.position.y - scroll), rect, tint)


## Statues and arches half lost in the dark, one per stretch of trench, alternating sides.
static func _ruins(ci: CanvasItem, rect: Rect2, depth_row: float) -> void:
	var alpha := ruin_alpha(depth_row)
	var tex := PackArt.texture("props")
	if alpha <= 0.0 or tex == null:
		return
	var scroll := depth_row * UiMetrics.ROW_HEIGHT * 0.55
	var period := 300.0
	var first := floori(scroll / period) - 1
	for k in range(first, first + 4):
		var y := rect.position.y + k * period - scroll + 40.0
		var prop := "pillar" if k % 2 == 0 else "pillar_moss"
		var region := PackArt.prop_region(prop)
		var x := rect.position.x - 52.0 if k % 2 == 0 else rect.end.x - region.size.x + 52.0
		blit_region(ci, tex, region, Vector2(x, y), rect, Color(0.5, 0.7, 0.75, alpha))


## Seaweed, coral and bush along the rock edges, swapped in for the drawn kelp.
static func _plants(ci: CanvasItem, rect: Rect2, base: Color, depth_row: float, time: float) -> void:
	var tex := PackArt.texture("props")
	if tex == null:
		return
	var scroll := depth_row * UiMetrics.ROW_HEIGHT * PARALLAX
	var first := floori(scroll / SILHOUETTE_PERIOD) - 1
	var dim := lerpf(0.9, 0.4, clampf(depth_row / DEEPEN_ROWS, 0.0, 1.0))
	for k in range(first, first + 6):
		for side in 2:
			var seed_n := k * 2 + side
			if UiKit.noise(seed_n + 90) < 0.5:
				continue
			var prop: String = ["seaweed", "coral", "bush"][int(UiKit.noise(seed_n + 7) * 3.0) % 3]
			var region := PackArt.prop_region(prop)
			var y := rect.position.y + k * SILHOUETTE_PERIOD - scroll + 20.0 + UiKit.noise(seed_n + 3) * 30.0
			var sway := roundf(sin(time * 1.1 + seed_n) * 1.0)
			var x := rect.position.x - 8.0 + sway if side == 0 else rect.end.x - region.size.x + 8.0 + sway
			blit_region(ci, tex, region, Vector2(x, y), rect, Color(dim, dim, dim, 0.95))


## Three fish drifting through the background water. Scenery only.
static func _fish(ci: CanvasItem, rect: Rect2, base: Color, time: float) -> void:
	var kinds := ["fish", "fish_big", "fish_dart"]
	var tint := Color(0.55, 0.7, 0.85, 0.75).lerp(base.lightened(0.2), 0.25)
	for i in kinds.size():
		var here := fish_position(i, time, rect)
		var ahead := fish_position(i, time + 0.2, rect)
		PackArt.draw_fish(ci, kinds[i], here, ahead.x > here.x, time + i, tint)


## The purple crystal caverns and broken temple of Super Grotto Escape, fading in below the
## twilight: a far crystal wall, rock arms on a slower layer and a ruined skyline on the floor.
static func _grotto(ci: CanvasItem, rect: Rect2, depth_row: float) -> void:
	var weight := abyss_weight(depth_row)
	if weight <= 0.0 or not PackArt.has("grotto_back"):
		return
	var back := PackArt.texture("grotto_back")
	var scroll := fposmod(depth_row * UiMetrics.ROW_HEIGHT * 0.2, back.get_height())
	for tile in 2:
		blit_region(ci, back, Rect2(Vector2.ZERO, back.get_size()), Vector2(rect.position.x - 17.0, rect.position.y - scroll + tile * back.get_height()), rect, Color(1, 1, 1, 0.6 * weight))
	var middle := PackArt.texture("grotto_middle")
	var arm_scroll := clampf(depth_row * UiMetrics.ROW_HEIGHT * PARALLAX, 0.0, 40.0)
	blit_region(ci, middle, Rect2(Vector2.ZERO, middle.get_size()), Vector2(rect.position.x - 50.0, rect.position.y - arm_scroll), rect, Color(0.85, 0.8, 1.0, 0.8 * weight))
	var far := PackArt.texture("grotto_far")
	blit_region(ci, far, Rect2(Vector2.ZERO, far.get_size()), Vector2(rect.position.x - 40.0, rect.end.y - far.get_height()), rect, Color(0.8, 0.75, 1.0, 0.85 * weight))


## The Underwater Fantasy seabed (statue, kelp, rocks and sand) resting on the trench floor.
static func _seabed(ci: CanvasItem, rect: Rect2, depth_row: float, floor_y: float) -> void:
	var tex := PackArt.texture("seabed")
	if tex == null or not seabed_visible(floor_y, rect):
		return
	var shade := lerpf(1.0, 0.55, clampf(depth_row / DEEPEN_ROWS, 0.0, 1.0))
	var origin := seabed_origin(floor_y)
	blit_region(ci, tex, Rect2(Vector2(120, 0), Vector2(rect.size.x, tex.get_height())), Vector2(rect.position.x, origin.y), rect, Color(shade, shade, shade, 0.95))
