class_name TerrainRim
extends Control

## Finishing layer for the decorative terrain: dims the walls toward the shaft edges,
## then outlines every edge where terrain meets open water with a hand-cut looking
## rim (jittered line, a few rubble nubs, light on top faces and dark underneath), so
## the walls merge into one carved mass around the swim path.

const RIM_TOP := Color("#A5E0F0")
const RIM_SIDE := Color("#6FB4D0")
const RIM_BOTTOM := Color("#3F7C99")
const SHADE := Color("#070D1E")
const NUB_FILL := Color("#27355A")
const WALL_DIM := 0.5
const JITTER_STEPS := 4

var terrain: TileMapLayer = null
var edge: float = 0.0
var skip_cols: int = 0
var path_col: int = 0

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if terrain == null or edge <= 0.0:
		return
	_draw_side_dimming()
	var width := maxf(roundf(edge * 0.045), 2.0)
	var edges: Array = []
	for cell in terrain.get_used_cells():
		if absi(cell.x) >= skip_cols:
			continue
		for d in DIRS.size():
			var dir := DIRS[d]
			if dir.y == -1 and cell.y == 0:
				continue
			if terrain.get_cell_source_id(cell + dir) == -1:
				edges.append([cell, dir])
	for entry in edges:
		_draw_shade(entry[0], entry[1], width)
	for entry in edges:
		_draw_nubs(entry[0], entry[1], width)
	for entry in edges:
		_draw_rim(entry[0], entry[1], width)


func _draw_side_dimming() -> void:
	var centre := terrain.position.x + edge * 0.5
	var reach := edge * 1.6
	var h := size.y
	var clear := Color(SHADE.r, SHADE.g, SHADE.b, 0.0)
	var dark := Color(SHADE.r, SHADE.g, SHADE.b, WALL_DIM)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(centre - reach, 0), Vector2(centre - reach, h), Vector2(0, h)]),
		PackedColorArray([dark, clear, clear, dark]))
	draw_polygon(PackedVector2Array([Vector2(centre + reach, 0), Vector2(size.x, 0), Vector2(size.x, h), Vector2(centre + reach, h)]),
		PackedColorArray([clear, dark, dark, clear]))


## Point `i` of `JITTER_STEPS` along the face of `cell` looking toward `dir`. The
## wobble is hashed on the shared grid position, so neighbouring cells agree on it.
func _face_point(cell: Vector2i, dir: Vector2i, i: int, width: float) -> Vector2:
	var origin := terrain.position + Vector2(cell) * edge
	var t := float(i) / float(JITTER_STEPS)
	var inward := Vector2(-dir)
	var base: Vector2
	var key: float
	if dir.y != 0:
		var gy := cell.y + (1 if dir.y > 0 else 0)
		base = origin + Vector2(edge * t, edge if dir.y > 0 else 0.0)
		key = UiKit.noise((cell.x * JITTER_STEPS + i) * 19 + gy * 97 + 9)
	else:
		var gx := cell.x + (1 if dir.x > 0 else 0)
		base = origin + Vector2(edge if dir.x > 0 else 0.0, edge * t)
		key = UiKit.noise(gx * 131 + (cell.y * JITTER_STEPS + i) * 17 + 5)
	var wobble := floorf(key * 3.0) * width * 0.6
	return base + inward * wobble


func _face_points(cell: Vector2i, dir: Vector2i, width: float, offset: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(JITTER_STEPS + 1):
		pts.append(_face_point(cell, dir, i, width) + Vector2(-dir) * offset)
	return pts


func _draw_shade(cell: Vector2i, dir: Vector2i, width: float) -> void:
	draw_polyline(_face_points(cell, dir, width, width * 1.5), SHADE, width * 2.4)


func _draw_rim(cell: Vector2i, dir: Vector2i, width: float) -> void:
	var colour := RIM_SIDE
	if dir.y == -1:
		colour = RIM_TOP
	elif dir.y == 1:
		colour = RIM_BOTTOM
	draw_polyline(_face_points(cell, dir, width, width * 0.5), colour, width)


## Small rubble bumps pushed out into the water. Never toward the swim column.
func _draw_nubs(cell: Vector2i, dir: Vector2i, width: float) -> void:
	if dir.y == 0 and cell.x + dir.x == path_col:
		return
	for j in JITTER_STEPS:
		var h := UiKit.noise(cell.x * 37 + cell.y * 59 + (dir.x + 2 * dir.y + 3) * 11 + j * 3)
		if h > 0.16:
			continue
		var depth := edge * (0.07 + 0.08 * UiKit.noise(j * 7 + cell.y * 5 + cell.x))
		var a := _face_point(cell, dir, j, width)
		var b := _face_point(cell, dir, j + 1, width)
		var out := Vector2(dir) * depth
		var pts := PackedVector2Array([a, a + out + (b - a) * 0.15, b + out - (b - a) * 0.15, b])
		draw_colored_polygon(pts, NUB_FILL)
		draw_polyline(PackedVector2Array([a, pts[1], pts[2], b]), RIM_SIDE if dir.y != -1 else RIM_TOP, maxf(width * 0.8, 2.0))
