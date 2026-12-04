class_name Fish
extends Control

## Five fish swim across the mid water (ART_BIBLE 4.4). They ignore the player and
## stop when the motion toggle is off.

const FPS := 6.0

var _sheets: Array[Dictionary] = []
var _seed: int = 1
var _clock: float = 0.0
var _frame_widths: Array[int] = []


func configure(stratum: StringName, seed_number: int) -> void:
	_sheets = StratumView.fish(stratum)
	_seed = seed_number
	_frame_widths = []
	for index in get_child_count():
		var swimmer := get_child(index) as Sprite2D
		var sheet := _sheets[int(TrenchLayout.mix(_seed, index, 41) % _sheets.size())]
		swimmer.texture = sheet.texture
		_frame_widths.append(sheet.frame_width)
		swimmer.flip_h = TrenchLayout.mix(_seed, index, 42) % 2 != 0
	_swim()


func _process(delta: float) -> void:
	if not MotionSetting.enabled or not is_visible_in_tree():
		return
	_clock += delta
	_swim()


func _swim() -> void:
	if _sheets.is_empty() or size.x <= 0.0:
		return
	for index in get_child_count():
		var swimmer := get_child(index) as Sprite2D
		var frame_w: int = _frame_widths[index]
		var heading := -1.0 if TrenchLayout.mix(_seed, index, 42) % 2 == 0 else 1.0
		var speed := 10.0 + float(TrenchLayout.mix(_seed, index, 43) % 20)
		var lane := 0.1 + 0.8 * float(TrenchLayout.mix(_seed, index, 44) % 1000) / 1000.0
		var travel := size.x + frame_w * 2.0
		var offset := float(TrenchLayout.mix(_seed, index, 45) % 1000) / 1000.0 * travel
		swimmer.frame = int(_clock * FPS + index) % 4
		swimmer.position = Vector2(floorf(fposmod(offset + heading * speed * _clock, travel) - frame_w), floorf(size.y * lane))
