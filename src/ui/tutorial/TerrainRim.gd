class_name TerrainRim
extends Control

## Bright outline along every edge where decorative terrain meets open water, so the
## wall tiles merge into one carved mass instead of reading as a grid of blocks.

const RIM_COLOUR := Color("#7FC4DC")
const RIM_SHADE := Color("#0A1226")

var terrain: TileMapLayer = null
var edge: float = 0.0
var skip_cols: int = 0
var skip_top_row: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if terrain == null or edge <= 0.0:
		return
	var width := maxf(roundf(edge * 0.045), 2.0)
	for cell in terrain.get_used_cells():
		if absi(cell.x) >= skip_cols:
			continue
		var origin := terrain.position + Vector2(cell) * edge
		var open := {
			Vector2i(0, -1): cell.y > skip_top_row,
			Vector2i(0, 1): true,
			Vector2i(-1, 0): true,
			Vector2i(1, 0): true,
		}
		for dir in open:
			if not open[dir] or terrain.get_cell_source_id(cell + dir) != -1:
				continue
			var a := origin
			var b := origin
			if dir == Vector2i(0, -1):
				b += Vector2(edge, 0)
			elif dir == Vector2i(0, 1):
				a += Vector2(0, edge)
				b += Vector2(edge, edge)
			elif dir == Vector2i(-1, 0):
				b += Vector2(0, edge)
			else:
				a += Vector2(edge, 0)
				b += Vector2(edge, edge)
			var inward := Vector2(-dir) * width * 1.5
			draw_line(a + inward, b + inward, RIM_SHADE, width * 2.0)
			draw_line(a + Vector2(-dir) * width * 0.5, b + Vector2(-dir) * width * 0.5, RIM_COLOUR, width)
