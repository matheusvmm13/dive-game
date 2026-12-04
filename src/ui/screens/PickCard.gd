extends Button

signal picked(option: int)

var _option: int = -1


func setup(option: int, title: String) -> void:
	_option = option
	text = title


func _ready() -> void:
	custom_minimum_size = Vector2(220, 36)
	pressed.connect(func() -> void: picked.emit(_option))
