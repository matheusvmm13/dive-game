class_name SparkBurst
extends CPUParticles2D

## A short burst of square pixels in one palette colour (ART_BIBLE 12: gold sparks, brass coral
## chips, parchment steam, current streaks). Motion off: nothing plays.


func burst_at(global_point: Vector2, colour_name: String, count: int) -> void:
	if not MotionSetting.enabled or count <= 0:
		return
	global_position = global_point
	color = Palette.colour(colour_name)
	amount = count
	restart()
	emitting = true
