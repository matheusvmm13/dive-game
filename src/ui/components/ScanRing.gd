class_name ScanRing
extends Control

## The scan sweep (ART_BIBLE 6.1 stage 2): a ring of `gold` dither pixels grows from the
## character out to the scan range in 0.5 s. Motion off: the ring shows its full size for
## one beat and goes.

signal finished

const SWEEP_SECONDS := 0.5

var reach: float = 0.0
var _tween: Tween = null

@onready var ring: ColorRect = $Ring


func play(from: Vector2, range_px: float) -> void:
	reach = range_px
	var material := ring.material as ShaderMaterial
	material.set_shader_parameter("ring_colour", Palette.colour("gold"))
	material.set_shader_parameter("area_size", size)
	material.set_shader_parameter("centre", from)
	_set_radius(0.0)
	visible = true
	if _tween != null and _tween.is_running():
		_tween.kill()
	_tween = create_tween()
	if not MotionSetting.enabled:
		_set_radius(reach)
		_tween.tween_interval(0.15)
	else:
		_tween.tween_method(_set_radius, 0.0, reach, SWEEP_SECONDS)
	_tween.finished.connect(_done)


func _set_radius(value: float) -> void:
	(ring.material as ShaderMaterial).set_shader_parameter("radius", value)


func _done() -> void:
	visible = false
	_set_radius(0.0)
	finished.emit()
