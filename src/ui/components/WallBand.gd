class_name WallBand
extends Control

## One 32 px slice of a rock wall: the wall face cropped to the slice width, with a 2 px `ink` edge on the water side.

const BAND := 32
const EDGE_PX := 2

@onready var face: TextureRect = $Face
@onready var edge: ColorRect = $Edge


func setup(texture: Texture2D, width: int, band: int, side: int) -> void:
	size = Vector2(width + EDGE_PX, BAND)
	face.texture = texture
	face.position.y = -float(posmod(band, 2) * BAND)
	edge.color = Palette.colour("ink")
	if side < 0:
		face.position.x = 0.0
		edge.position.x = width
	else:
		face.position.x = EDGE_PX
		edge.position.x = 0.0
