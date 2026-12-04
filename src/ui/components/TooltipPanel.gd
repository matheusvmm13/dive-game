class_name TooltipPanel
extends PanelContainer

## One parchment note shared by every in-world name (ART_BIBLE 8). `show_tip` places it
## beside the thing the pointer is on; `hide_tip` removes it.

const GAP := 10.0
const EDGE := 8.0

@onready var icon: TextureRect = $Margin/Row/Icon
@onready var title: Label = $Margin/Row/Text/Title
@onready var body: Label = $Margin/Row/Text/Body


var _serial := 0


func show_tip(heading: String, text: String, anchor: Rect2, picture: Texture2D = null, above: bool = false) -> void:
	title.text = heading
	body.text = text
	icon.texture = picture
	icon.visible = picture != null
	visible = true
	modulate.a = 0.0
	_serial += 1
	_place_after_layout(anchor, _serial, above)


## Wrapped labels know their height only after one layout pass, so the note is placed on the next frame.
func _place_after_layout(anchor: Rect2, serial: int, above: bool) -> void:
	size = Vector2.ZERO
	await get_tree().process_frame
	if serial != _serial or not visible:
		return
	size = Vector2.ZERO
	var screen := get_viewport_rect().size
	var at := Vector2(anchor.end.x + GAP, anchor.position.y)
	if above:
		at = Vector2(anchor.get_center().x - size.x * 0.5, anchor.position.y - GAP - size.y)
	elif at.x + size.x > screen.x - EDGE:
		at.x = anchor.position.x - GAP - size.x
	at.x = clampf(at.x, EDGE, maxf(screen.x - size.x - EDGE, EDGE))
	at.y = clampf(at.y, EDGE, maxf(screen.y - size.y - EDGE, EDGE))
	global_position = at
	modulate.a = 1.0


func hide_tip() -> void:
	_serial += 1
	visible = false
