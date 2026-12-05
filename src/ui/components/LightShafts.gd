class_name LightShafts
extends Control

## The light shafts of ART_BIBLE 4.6: dither bands in `current` from the top left over the dive
## shaft, strong in the first third of a trench, faint in the second, gone in the last. The motion
## toggle off keeps them still.

const STEPS := {
	1: preload("res://assets/sprites/fx/fx_shafts_1_312x249.png"),
	2: preload("res://assets/sprites/fx/fx_shafts_2_312x249.png"),
}
const BREATH_SECONDS := 3.5
const BREATH_LOW := 0.7

var step: int = 0

var _tween: Tween = null

@onready var shafts: TextureRect = $Shafts


func _ready() -> void:
	add_to_group(&"motion_aware")


func set_depth(depth: int, length: int) -> void:
	show_step(LightSteps.dim_step(depth, length))


func show_step(value: int) -> void:
	step = clampi(value, 0, 3)
	visible = STEPS.has(step)
	if visible:
		shafts.texture = STEPS[step]
	if _breathing() != (_tween != null and _tween.is_valid()):
		apply_motion()


## Called when the shafts show or hide, and by `Shell` when the Motion toggle changes.
func apply_motion() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	shafts.modulate.a = 1.0
	if not _breathing():
		return
	_tween = create_tween().set_loops()
	_tween.tween_property(shafts, "modulate:a", BREATH_LOW, BREATH_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(shafts, "modulate:a", 1.0, BREATH_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _breathing() -> bool:
	return visible and MotionSetting.enabled
