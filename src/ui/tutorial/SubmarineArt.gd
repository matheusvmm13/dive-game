class_name SubmarineArt
extends Control

## Flat placeholder submarine that docks above the first swim tile (the hatch). Drawn
## from a few rounded boxes in the shaft palette, so it scrolls away with the trench
## as the diver descends and can be swapped for sprite art later.

const OUTLINE := Color("#070D1E")
const HULL := Color("#D9A63A")
const HULL_LIGHT := Color("#F4D472")
const HULL_DARK := Color("#8A5F1C")
const GLASS := Color("#7FD8F0")

## Hull width / height and tower height, in tile edges.
const HULL_W := 2.3
const HULL_H := 0.5
const TOWER_H := 0.2

var edge: float = 0.0
## Horizontal centre and the y of the berth tile's top edge (host-local).
var centre_x: float = 0.0
var berth_top: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _box(rect: Rect2, fill: Color, border: Color, radius: float, border_w: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(int(border_w))
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, rect)


func _draw() -> void:
	if edge <= 0.0:
		return
	var u := edge
	var ow := maxf(roundf(u * 0.04), 2.0)
	var hull_w := HULL_W * u
	var hull_h := HULL_H * u
	var hull_bottom := berth_top + u * 0.04
	var hull := Rect2(centre_x - hull_w * 0.5, hull_bottom - hull_h, hull_w, hull_h)
	var tower := Rect2(centre_x - u * 0.62, hull.position.y - u * TOWER_H + ow, u * 0.5, u * TOWER_H + ow)
	_box(Rect2(centre_x - u * 0.2, berth_top - u * 0.1, u * 0.4, u * 0.2), HULL_DARK, OUTLINE, u * 0.04, ow)
	var peri_x := tower.position.x + tower.size.x * 0.7
	_box(Rect2(peri_x, tower.position.y - u * 0.1, u * 0.07, u * 0.14), OUTLINE, OUTLINE, 0.0, 0.0)
	_box(Rect2(peri_x, tower.position.y - u * 0.1, u * 0.2, u * 0.07), OUTLINE, OUTLINE, 0.0, 0.0)
	_box(tower, HULL, OUTLINE, u * 0.08, ow)
	_box(hull, HULL, OUTLINE, u * 0.22, ow)
	draw_rect(Rect2(hull.position.x + u * 0.2, hull.position.y + ow * 1.5, hull.size.x - u * 0.4, ow * 1.4), HULL_LIGHT)
	draw_rect(Rect2(hull.position.x + u * 0.2, hull.end.y - ow * 3.0, hull.size.x - u * 0.4, ow * 1.6), HULL_DARK)
	for px in [0.35, 0.7, 1.05]:
		var c := Vector2(centre_x + u * px - u * 0.15, hull.position.y + hull_h * 0.48)
		draw_circle(c, u * 0.085, OUTLINE)
		draw_circle(c, u * 0.055, GLASS)
	_box(Rect2(hull.position.x - u * 0.16, hull.position.y + hull_h * 0.3, u * 0.2, hull_h * 0.4), HULL_DARK, OUTLINE, u * 0.03, ow)
	_box(Rect2(hull.position.x - u * 0.22, hull.position.y + hull_h * 0.05, u * 0.07, hull_h * 0.9), HULL, OUTLINE, u * 0.02, ow)
