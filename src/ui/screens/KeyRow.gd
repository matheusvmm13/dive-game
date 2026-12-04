extends HBoxContainer

signal key_pressed

var _action: StringName = &""


func set_row(action: StringName, key_text: String) -> void:
	_action = action
	$ActionLabel.text = DisplayNames.key_action(String(action))
	$KeyButton.text = key_text


func set_key_text(key_text: String) -> void:
	$KeyButton.text = key_text


func action_name() -> StringName:
	return _action


func _ready() -> void:
	$KeyButton.pressed.connect(func() -> void: key_pressed.emit())
