class_name PointerHints
extends RefCounted

## Whether keycap hints (the 1-5 on the belt) are worth drawing: only for a fine pointer
## (a mouse and keyboard), never for touch. Touch input wins as soon as a real touch is
## seen; a real mouse or key press (not the mouse a touch emulates) wins it back. A phone
## with a touchscreen starts in touch mode, a desktop starts in fine-pointer mode.

var touch: bool


func _init(touchscreen: bool = false) -> void:
	touch = touchscreen


var keycaps_visible: bool:
	get:
		return not touch


## Feed every input event through here; returns true when the mode changed.
func observe(event: InputEvent) -> bool:
	var before := touch
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch = true
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			touch = false
	elif event is InputEventKey and event.pressed:
		touch = false
	return touch != before
