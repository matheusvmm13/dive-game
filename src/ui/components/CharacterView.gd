class_name CharacterView
extends Control

## The diver (ART_BIBLE 5). A 32x38 sprite that stands with its feet on the bottom edge of this
## node. `PlayColumn` places it on the stand point of a ledge and sets the zoom as scale;
## `CharacterMotion` says which state plays. There is no physics body. Motion off: one frame of
## each state, no particles.

const SIZE := Vector2(32, 38)

@onready var body: AnimatedSprite2D = $Sprite
@onready var bubbles: BubbleBurst = $Helmet/Bubbles

var state: StringName = CharacterMotion.IDLE


func _ready() -> void:
	add_to_group(&"motion_aware")
	idle()


## Called by `Shell` when the Motion toggle changes: the current state plays or freezes.
func apply_motion() -> void:
	play_state(state)


func play_state(next: StringName) -> void:
	state = next
	var still := not MotionSetting.enabled
	body.play(next)
	if still:
		body.stop()
		body.frame = 0


func idle() -> void:
	face(0)
	stretch(1.0)
	play_state(CharacterMotion.IDLE)


## 1 faces right, -1 faces left, 0 faces the camera.
func face(direction: int) -> void:
	body.flip_h = direction < 0


## Vertical stretch about the feet (the dive).
func stretch(factor: float) -> void:
	body.scale = Vector2(1.0, factor)
	body.position = Vector2(0.0, SIZE.y * (1.0 - factor))


func burst(strength: int = 1) -> void:
	bubbles.burst(strength)


## Centre of the sprite on screen, scale included.
func global_centre() -> Vector2:
	return global_position + SIZE * scale * 0.5
