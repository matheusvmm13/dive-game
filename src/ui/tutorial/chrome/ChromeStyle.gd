class_name ChromeStyle
extends RefCounted

## Shared look for the quiet Lesson 1 chrome: one dark glass plate, one cool edge,
## and a handful of drawn glyphs (no font glyphs, so they survive the Web export).

static var PLATE: Color
static var PLATE_SOLID: Color
static var EDGE: Color
static var EDGE_DIM: Color
static var TRACK: Color
const RADIUS := 7


static func _static_init() -> void:
	PLATE = Palette.colour("ink")
	PLATE.a = 0.8
	PLATE_SOLID = Palette.colour("ink")
	EDGE = Palette.colour("sea")
	EDGE_DIM = Palette.colour("trench")
	TRACK = Palette.colour("deep")

static var _plate_box: StyleBoxFlat = null


static func plate(ci: CanvasItem, rect: Rect2, edge: Color = Color(-1, -1, -1, -1), fill: Color = Color(-1, -1, -1, -1)) -> void:
	if edge.a < 0.0:
		edge = EDGE
	if fill.a < 0.0:
		fill = PLATE
	if _plate_box == null:
		_plate_box = StyleBoxFlat.new()
		_plate_box.set_corner_radius_all(RADIUS)
		_plate_box.set_border_width_all(1)
	_plate_box.bg_color = fill
	_plate_box.border_color = edge
	ci.draw_style_box(_plate_box, rect)


static func rounded(ci: CanvasItem, rect: Rect2, fill: Color, radius: int, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	if border_w > 0:
		box.border_color = border
		box.set_border_width_all(border_w)
	ci.draw_style_box(box, rect)


## A cluster of rising air bubbles: the oxygen glyph.
static func bubbles(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	ci.draw_arc(c + Vector2(-2, 3), 5.5, 0.0, TAU, 18, colour, 1.6)
	ci.draw_arc(c + Vector2(4, -4), 3.2, 0.0, TAU, 14, colour, 1.4)
	ci.draw_circle(c + Vector2(-4, 1), 1.2, Color(colour, 0.8))
	ci.draw_circle(c + Vector2(-5, -7), 1.4, Color(colour, 0.7))


## Two stacked chevrons pointing down: the depth glyph.
static func depth_arrow(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	UiKit.chevron(ci, c + Vector2(0, -3), 5.0, true, colour)
	UiKit.chevron(ci, c + Vector2(0, 3), 5.0, true, Color(colour, 0.55))


## A small rucksack: the pack glyph.
static func pack(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	rounded(ci, Rect2(c + Vector2(-6, -7), Vector2(12, 14)), Color(colour, 0.30), 5, colour, 1)
	ci.draw_line(c + Vector2(-5, -2), c + Vector2(5, -2), colour, 1.2)
	rounded(ci, Rect2(c + Vector2(-3.5, 2), Vector2(7, 4)), Color(colour, 0.55), 1)


static func check(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	ci.draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 3.5), c + Vector2(5, -4)]), colour, 2.2)


static func cross(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	ci.draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), colour, 2.0)
	ci.draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), colour, 2.0)


## Two arrows chasing round: the cycle (soft flush) glyph.
static func cycle(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	ci.draw_arc(c, 5.0, PI * 0.15, PI * 0.95, 8, colour, 1.8)
	ci.draw_arc(c, 5.0, PI * 1.15, PI * 1.95, 8, colour, 1.8)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 2), c + Vector2(-2, 2.5), c + Vector2(-4.5, 6)]), colour)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(6, -2), c + Vector2(2, -2.5), c + Vector2(4.5, -6)]), colour)
