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

var _base_y: float = 0.0
var _bob: Tween = null


func _ready() -> void:
	_base_y = sub.position.y
	timer.wait_time = BUBBLE_EVERY
	timer.timeout.connect(func() -> void: diver.burst(1))
	add_to_group(&"motion_aware")
	apply_motion()


## Called at once and again by `Shell` when the Motion toggle changes.
func apply_motion() -> void:
	if _bob != null and _bob.is_valid():
		_bob.kill()
	_bob = null
	stern_bubbles.emitting = MotionSetting.enabled
	sub.position.y = _base_y
	if not MotionSetting.enabled:
		timer.stop()
		return
	_bob = create_tween().set_loops()
	_bob.tween_property(sub, "position:y", _base_y + BOB_PIXELS, BOB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob.tween_property(sub, "position:y", _base_y - BOB_PIXELS, BOB_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	timer.start()
