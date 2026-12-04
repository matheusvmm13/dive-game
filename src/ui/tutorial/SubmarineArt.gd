class_name SubmarineArt
extends Control

## The submarine docked over the first swim tile (the hatch), running off the top of
## the shaft like the boat sits above the frame. Sized from the tile edge, so it reads
## as the dive berth, and scrolls away with the trench as the diver descends.

const OUTLINE := Color("#070D1E")
const HULL_DARK := Color("#7C5719")
const HULL_TEX := preload("res://assets/sprites/props/sub_hull_128.png")

## Sprite side in tile edges, and where the hull bottom sits in the sprite (0..1).
const SPRITE_SIDE := 2.7
const HULL_BOTTOM := 0.79

var edge: float = 0.0
## Horizontal centre and the y of the berth tile's top edge (host-local).
var centre_x: float = 0.0
var berth_top: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	if edge <= 0.0:
		return
	var u := edge
	var ow := maxf(roundf(u * 0.04), 2.0)
	var side := SPRITE_SIDE * u
	var top := berth_top + ow - HULL_BOTTOM * side
	draw_texture_rect(HULL_TEX, Rect2(centre_x - side * 0.5, top, side, side), false)
	var hatch := Rect2(centre_x - u * 0.34, berth_top - u * 0.16, u * 0.68, u * 0.16 + ow)
	var box := StyleBoxFlat.new()
	box.bg_color = HULL_DARK
	box.border_color = OUTLINE
	box.set_border_width_all(int(ow))
	box.corner_radius_top_left = int(u * 0.05)
	box.corner_radius_top_right = int(u * 0.05)
	draw_style_box(box, hatch)
