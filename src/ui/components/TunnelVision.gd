class_name TunnelVision
extends Control

## The low-air frame of ART_BIBLE 4.6: dither of `ink` that grows in from the screen edge in 3
## steps and never reaches the middle 640x480. Motion off keeps the steps and drops the fade
## between them.

const FADE := 0.3
const FRAMES := {
	1: preload("res://assets/sprites/fx/fx_tunnel_f01_128.png"),
	2: preload("res://assets/sprites/fx/fx_tunnel_f02_128.png"),
	3: preload("res://assets/sprites/fx/fx_tunnel_f03_128.png"),
}

var step: int = 0
var _tween: Tween = null

@onready var frame: NinePatchRect = $Frame


func set_air(o2: int, max_o2: int, drain: int) -> void:
	show_step(LightSteps.tunnel_step(o2, max_o2, drain))


func show_step(value: int) -> void:
	value = clampi(value, 0, 3)
	if value == step and is_node_ready():
		return
	step = value
	if _tween != null and _tween.is_running():
		_tween.kill()
	if not MotionSetting.enabled or step == 0 or not frame.visible:
		_apply()
		return
	_tween = create_tween()
	_tween.tween_property(frame, "modulate:a", 0.0, FADE * 0.5)
	_tween.tween_callback(_apply)
	_tween.tween_property(frame, "modulate:a", 1.0, FADE * 0.5)


func _apply() -> void:
	frame.visible = step > 0
	frame.modulate.a = 1.0
	if step > 0:
		frame.texture = FRAMES[step]
