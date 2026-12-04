class_name TitleHero
extends Control

## The title picture: the submarine over a ledge with the diver on it. The hull bobs and the
## helmet lets out a bubble now and then. Motion off keeps the picture still.

const BOB_PIXELS := 6.0
const BOB_SECONDS := 2.4
const BUBBLE_EVERY := 2.6

@onready var sub: TextureRect = $Sub
@onready var diver: CharacterView = $Diver
@onready var stern_bubbles: CPUParticles2D = $SternBubbles
@onready var timer: Timer = $BubbleTimer


func _ready() -> void:
	stern_bubbles.emitting = MotionSetting.enabled
	if not MotionSetting.enabled:
		timer.stop()
		return
	var base := sub.position.y
	var bob := create_tween().set_loops()
	bob.tween_property(sub, "position:y", base + BOB_PIXELS, BOB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(sub, "position:y", base - BOB_PIXELS, BOB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	timer.wait_time = BUBBLE_EVERY
	timer.timeout.connect(func() -> void: diver.burst(1))
	timer.start()
