extends Button

signal chosen(id: String)

var _id: String = ""


func setup(id: String, title: String, found: bool, is_new: bool) -> void:
	_id = id
	$NameLabel.text = title if found else ""
	$NewTag.visible = found and is_new
	$Sprite.color = Color(0.85, 0.78, 0.45) if found else Color(0.12, 0.13, 0.16)
	modulate = Color(1, 1, 1) if found else Color(0.45, 0.48, 0.55)
	tooltip_text = title if found else "???"


func _ready() -> void:
	custom_minimum_size = Vector2(148, 72)
	pressed.connect(func() -> void: chosen.emit(_id))
