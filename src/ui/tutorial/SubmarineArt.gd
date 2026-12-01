class_name SubmarineArt
extends Control

## Flat placeholder for the submarine's underside: just the hull base docked over the
## first swim tile (the hatch), running off the top of the shaft like the boat sits
## above the frame. Sized from the tile edge, so it reads as the dive berth rather
## than a toy boat, and scrolls away with the trench as the diver descends.

const OUTLINE := Color("#070D1E")
const HULL := Color("#C99A38")
const HULL_LIGHT := Color("#E8C468")
const HULL_DARK := Color("#7C5719")
const GLASS := Color("#7FD8F0")

## Hull width and visible height, in tile edges. The hull is a little taller than the
## headroom above row 0, so its top is cut off by the shaft frame.
const HULL_W := 1.7
const HULL_H := 0.9

var edge: float = 0.0
## Horizontal centre and the y of the berth tile's top edge (host-local).
var centre_x: float = 0.0
var berth_top: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _box(rect: Rect2, fill: Color, radius_bottom: float, radius_top: float, border_w: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = OUTLINE
	box.set_border_width_all(int(border_w))
	box.corner_radius_bottom_left = int(radius_bottom)
	box.corner_radius_bottom_right = int(radius_bottom)
	box.corner_radius_top_left = int(radius_top)
	box.corner_radius_top_right = int(radius_top)
	draw_style_box(box, rect)


func _draw() -> void:
	if edge <= 0.0:
		return
	var u := edge
	var ow := maxf(roundf(u * 0.04), 2.0)
	var hull_w := HULL_W * u
	var bottom := berth_top + ow
	var hull := Rect2(centre_x - hull_w * 0.5, bottom - HULL_H * u, hull_w, HULL_H * u)
	_box(hull, HULL, u * 0.34, 0.0, ow)
	draw_rect(Rect2(hull.position.x + ow, hull.position.y, hull.size.x - ow * 2.0, ow * 2.0), HULL_LIGHT)
	var belly := Rect2(hull.position.x + u * 0.18, hull.end.y - u * 0.2, hull.size.x - u * 0.36, u * 0.12)
	draw_rect(belly, HULL_DARK)
	draw_line(Vector2(hull.position.x + ow, hull.position.y + u * 0.42), Vector2(hull.end.x - ow, hull.position.y + u * 0.42), HULL_DARK, ow)
	for side in [-1.0, 1.0]:
		var c := Vector2(centre_x + side * u * 0.58, hull.position.y + u * 0.2)
		draw_circle(c, u * 0.085, OUTLINE)
		draw_circle(c, u * 0.052, GLASS)
	var hatch := Rect2(centre_x - u * 0.34, berth_top - u * 0.16, u * 0.68, u * 0.16 + ow)
	_box(hatch, HULL_DARK, 0.0, u * 0.05, ow)
