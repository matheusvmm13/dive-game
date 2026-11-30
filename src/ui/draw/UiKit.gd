class_name UiKit
extends RefCounted

## Small drawing helpers shared by every painter. Placeholder art: flat shapes
## and text, no asset files.

const INK := Color("#E2F3FF")
const DIM := Color("#7C93AD")
const PANEL := Color("#0B1220")
const PANEL_EDGE := Color("#24344D")
const GOOD := Color("#2DD4BF")
const WARN := Color("#FBBF24")
const BAD := Color("#F05252")
const GOLD := Color("#FACC15")

const DOT_COLOURS := {
	1: Color("#A7F3D0"),
	2: Color("#FDE68A"),
	3: Color("#FDBA74"),
	4: Color("#F0ABFC"),
	5: Color("#F87171"),
}

const CARD_COLOURS := {
	ConveyorState.ID_TOW: Color("#B45309"),
	ConveyorState.ID_REBREATHER: Color("#0F766E"),
	ConveyorState.ID_SALVAGE: Color("#15803D"),
	ConveyorState.ID_SONAR: Color("#6D28D9"),
	ConveyorState.ID_PROPELLERS: Color("#A16207"),
}


static func font() -> Font:
	return ThemeDB.fallback_font


static func text(ci: CanvasItem, pos: Vector2, label: String, size: int, colour: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	ci.draw_string(font(), pos, label, align, width, size, colour)


## Word-wrapped text whose first line sits on `baseline`.
static func paragraph(ci: CanvasItem, pos: Vector2, label: String, size: int, colour: Color, width: float) -> void:
	ci.draw_multiline_string(font(), pos, label, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, colour)


## Text centred inside a rectangle.
static func text_in(ci: CanvasItem, rect: Rect2, label: String, size: int, colour: Color) -> void:
	var baseline := rect.position.y + rect.size.y / 2.0 + size * 0.36
	ci.draw_string(font(), Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, colour)


static func box(ci: CanvasItem, rect: Rect2, fill: Color, border: Color = Color(0, 0, 0, 0)) -> void:
	ci.draw_rect(rect, fill)
	if border.a > 0.0:
		ci.draw_rect(rect, border, false, 1.0)


static func button(ci: CanvasItem, rect: Rect2, label: String, enabled: bool = true, active: bool = false, size: int = 9) -> void:
	var fill := PANEL_EDGE if enabled else PANEL
	if active:
		fill = Color("#1D4ED8")
	box(ci, rect, fill, GOOD if active else PANEL_EDGE)
	text_in(ci, rect, label, size, INK if enabled else DIM)


static func disc(ci: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	ci.draw_circle(centre, radius, colour)


static func triangle(ci: CanvasItem, centre: Vector2, size: float, pointing_down: bool, colour: Color) -> void:
	var dy := size if pointing_down else -size
	ci.draw_colored_polygon(PackedVector2Array([
		centre + Vector2(-size, -dy * 0.7), centre + Vector2(size, -dy * 0.7), centre + Vector2(0, dy * 0.8)]), colour)


## Icons are drawn as shapes: the Web export has no font with star or bolt glyphs.
static func star(ci: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + i * PI / 5.0
		var r := radius if i % 2 == 0 else radius * 0.45
		points.append(centre + Vector2(cos(angle), sin(angle)) * r)
	ci.draw_colored_polygon(points, colour)


static func bolt(ci: CanvasItem, centre: Vector2, size: float, colour: Color) -> void:
	var shape := PackedVector2Array([Vector2(0.3, -1.0), Vector2(-0.5, 0.1), Vector2(-0.05, 0.1),
		Vector2(-0.3, 1.0), Vector2(0.5, -0.1), Vector2(0.05, -0.1)])
	var points := PackedVector2Array()
	for point in shape:
		points.append(centre + point * size)
	ci.draw_colored_polygon(points, colour)


static func text_width(label: String, size: int) -> float:
	return font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## "<star> label", centred on `centre_x`.
static func star_label_centred(ci: CanvasItem, centre_x: float, baseline_y: float, label: String, size: int, colour: Color) -> void:
	var width := text_width(label, size)
	var left := centre_x - (width + size) / 2.0
	star(ci, Vector2(left + size * 0.45, baseline_y - size * 0.38), size * 0.5, colour)
	text(ci, Vector2(left + size, baseline_y), label, size, colour)


## "<star> label", ending at `right_x`.
static func star_label_right(ci: CanvasItem, right_x: float, baseline_y: float, label: String, size: int, colour: Color) -> void:
	var width := text_width(label, size)
	star(ci, Vector2(right_x - width - size * 0.65, baseline_y - size * 0.38), size * 0.5, colour)
	text(ci, Vector2(right_x - width, baseline_y), label, size, colour)


## A button whose label is followed by a lightning bolt (batteries).
static func bolt_button(ci: CanvasItem, rect: Rect2, label: String, enabled: bool = true, active: bool = false, size: int = 9) -> void:
	var fill := PANEL_EDGE if enabled else PANEL
	if active:
		fill = Color("#1D4ED8")
	box(ci, rect, fill, GOOD if active else PANEL_EDGE)
	var width := text_width(label, size)
	var left := rect.position.x + (rect.size.x - width - size) / 2.0
	var baseline := rect.position.y + rect.size.y / 2.0 + size * 0.36
	text(ci, Vector2(left, baseline), label, size, INK if enabled else DIM)
	bolt(ci, Vector2(left + width + size * 0.55, rect.position.y + rect.size.y / 2.0), size * 0.5, GOLD)
