class_name SubmarineArt
extends Control

## The submarine docked over the first swim tile (the hatch), running off the top of
## the shaft like the boat sits above the frame. Sized from the tile edge, so it reads
## as the dive berth, and scrolls away with the trench as the diver descends.

## Sprite side in tile edges, and where the hull bottom sits in the sprite (0..1).
const SPRITE_SIDE := 2.7
const HULL_BOTTOM := 0.79

var edge: float = 0.0
## Horizontal centre and the y of the berth tile's top edge (host-local).
var centre_x: float = 0.0
var berth_top: float = 0.0

@onready var _hull: TextureRect = $Hull
@onready var _hatch: Panel = $Hatch


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	apply_layout()


## Places the hull sprite and the hatch from `edge`, `centre_x` and `berth_top`.
func apply_layout() -> void:
	if not is_node_ready():
		return
	var shown := edge > 0.0
	_hull.visible = shown
	_hatch.visible = shown
	if not shown:
		return
	var u := edge
	var ow := maxf(roundf(u * 0.04), 2.0)
	var side := SPRITE_SIDE * u
	var top := berth_top + ow - HULL_BOTTOM * side
	_hull.position = Vector2(centre_x - side * 0.5, top)
	_hull.size = Vector2(side, side)
	_hatch.position = Vector2(centre_x - u * 0.34, berth_top - u * 0.16)
	_hatch.size = Vector2(u * 0.68, u * 0.16 + ow)
	var box := _hatch.get_theme_stylebox("panel") as StyleBoxFlat
	box.set_border_width_all(int(ow))
	box.corner_radius_top_left = int(u * 0.05)
	box.corner_radius_top_right = int(u * 0.05)
