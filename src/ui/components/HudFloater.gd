class_name HudFloater
extends Label

## A short note that rises and fades beside a HUD object ("O2 +3"). Motion off: it shows in place
## for one beat and goes.

const RISE := 36.0
const HOLD := 0.7
const FADE := 0.4


func play(note: String, colour: Color, delay: float = 0.0) -> void:
	text = note
	add_theme_color_override("font_color", colour)
	modulate.a = 0.0
	var start_y := position.y
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "modulate:a", 1.0, 0.05)
	if MotionSetting.enabled:
		tween.set_parallel(true)
		tween.tween_property(self, "position:y", start_y - RISE, HOLD + FADE)
		tween.tween_property(self, "modulate:a", 0.0, FADE).set_delay(HOLD)
		tween.chain().tween_callback(queue_free)
	else:
		tween.tween_interval(HOLD)
		tween.tween_callback(queue_free)
