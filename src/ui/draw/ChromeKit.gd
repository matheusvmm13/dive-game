class_name ChromeKit
extends RefCounted

## In-dive chrome drawn only from PackPalette: translucent abyss rails with a lit edge,
## recessed wells, a glass tube, chunky pixel buttons and keycaps. The brass UiKit stays
## for the screens between dives; the diving screen is pack-tinted and high-contrast.

const RAIL_ALPHA := 0.78


## A rail or plate over the water: dark and translucent so the parallax shows through,
## with a one-pixel lit edge on the side that faces the well (`lit_right` for the left rail).
static func rail(ci: CanvasItem, rect: Rect2, lit_right: bool) -> void:
	ci.draw_rect(rect, Color(PackPalette.ABYSS, RAIL_ALPHA))
	var edge_x := rect.end.x - 1.0 if lit_right else rect.position.x
	ci.draw_rect(Rect2(edge_x, rect.position.y, 1, rect.size.y), PackPalette.WATER)
	var shade_x := rect.end.x - 2.0 if lit_right else rect.position.x + 1.0
	ci.draw_rect(Rect2(shade_x, rect.position.y, 1, rect.size.y), Color(PackPalette.ROCK_DARK, 0.8))


## A solid strip (the tray and the conveyor's rack): abyss with a lit top edge.
static func plate(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, PackPalette.ABYSS)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), PackPalette.WATER)
	ci.draw_rect(Rect2(rect.position.x, rect.position.y + 1, rect.size.x, 1), Color(PackPalette.ROCK_DARK, 0.8))


## A recessed slot: dark fill, pack-blue rim.
static func well(ci: CanvasItem, rect: Rect2, fill: Color = PackPalette.ROCK_DARK, rim: Color = PackPalette.WATER) -> void:
	ci.draw_rect(rect, rim)
	ci.draw_rect(rect.grow(-1), fill)
	ci.draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, 1), Color(0, 0, 0, 0.45))


## A tall glass tube; returns the glass rectangle to fill.
static func tube(ci: CanvasItem, rect: Rect2) -> Rect2:
	ci.draw_rect(rect, PackPalette.ROCK_DARK)
	ci.draw_rect(rect.grow(-1), PackPalette.WATER)
	var inner := rect.grow(-2)
	ci.draw_rect(inner, PackPalette.VOID)
	ci.draw_rect(Rect2(inner.position, Vector2(1, inner.size.y)), Color(1, 1, 1, 0.08))
	return inner


## A chunky pixel button face: lit top-left, shaded bottom-right, a bright rim when active.
static func button(ci: CanvasItem, rect: Rect2, enabled: bool = true, active: bool = false) -> void:
	var fill := PackPalette.DEEP if enabled else PackPalette.ROCK_DARK
	if active:
		fill = PackPalette.WATER
	ci.draw_rect(rect, fill)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), Color(PackPalette.SHINE, 0.45 if enabled else 0.15))
	ci.draw_rect(Rect2(rect.position, Vector2(1, rect.size.y)), Color(PackPalette.SHINE, 0.3 if enabled else 0.1))
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), Color(0, 0, 0, 0.5))
	ci.draw_rect(Rect2(rect.end.x - 1, rect.position.y, 1, rect.size.y), Color(0, 0, 0, 0.5))
	ci.draw_rect(rect, PackPalette.FOAM if active else (PackPalette.WATER if enabled else PackPalette.DEEP), false, 1.0)


## The ink for text on a button of this state.
static func button_ink(enabled: bool, active: bool) -> Color:
	if active or enabled:
		return PackPalette.WHITE
	return PackPalette.SHINE.darkened(0.2)


## A small keycap with one key name, shown only for a mouse and keyboard.
static func keycap(ci: CanvasItem, rect: Rect2, label: String) -> void:
	ci.draw_rect(rect, PackPalette.ROCK_DARK)
	ci.draw_rect(rect.grow(-1), PackPalette.FOAM)
	ci.draw_rect(Rect2(rect.position.x + 1, rect.end.y - 2, rect.size.x - 2, 1), PackPalette.ACCENT)
	UiKit.text_in(ci, Rect2(rect.position, rect.size - Vector2(0, 1)), label, 8, PackPalette.ABYSS)


## A dialog panel (tutorial prompt, hazard tooltip): deep water fill, a bright rim and a
## darker outer line; text on it is white.
static func panel(ci: CanvasItem, rect: Rect2, accent: Color = PackPalette.GOLD) -> void:
	ci.draw_rect(rect.grow(1), PackPalette.ABYSS)
	ci.draw_rect(rect, PackPalette.DEEP)
	ci.draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 1)), Color(PackPalette.SHINE, 0.35))
	ci.draw_rect(rect, accent, false, 1.0)
