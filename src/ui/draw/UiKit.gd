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

const TIER_COLOURS := {
	1: Color("#A7F3D0"),
	2: Color("#FDE68A"),
	3: Color("#FDBA74"),
	4: Color("#F0ABFC"),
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
