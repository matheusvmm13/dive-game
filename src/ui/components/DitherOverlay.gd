class_name DitherOverlay
extends Control

## The depth dim of ART_BIBLE 4.6: a checker of `ink` pixels (PNG, no alpha) over the far and mid
## layers of the shaft. Three steps, one for each third of the trench.

const STEPS := {
	1: preload("res://assets/sprites/fx/fx_dim_25_64.png"),
	2: preload("res://assets/sprites/fx/fx_dim_50_64.png"),
	3: preload("res://assets/sprites/fx/fx_dim_75_64.png"),
}

var step: int = 0

@onready var pattern: TextureRect = $Pattern


func set_depth(depth: int, length: int) -> void:
	show_step(LightSteps.dim_step(depth, length))


func show_step(value: int) -> void:
	step = clampi(value, 0, 3)
	pattern.visible = step > 0
	if step > 0:
		pattern.texture = STEPS[step]
