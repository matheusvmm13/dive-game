class_name BubbleBurst
extends CPUParticles2D

## A short rise of bubbles (ART_BIBLE 12). The motion toggle off: nothing plays.

const BASE_AMOUNT := 4
const PER_STRENGTH := 4


func burst(strength: int = 1) -> void:
	if not MotionSetting.enabled:
		return
	amount = BASE_AMOUNT + PER_STRENGTH * clampi(strength, 1, 4)
	restart()
	emitting = true
