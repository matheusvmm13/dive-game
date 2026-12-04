extends Button

signal picked(option: int)

var _option: int = -1


func setup(option: int, title: String, body: String = "", tier: String = "", icon: Texture2D = null) -> void:
	_option = option
	$TitleLabel.text = title
	$BodyLabel.text = body
	$BodyLabel.visible = body != ""
	$TierTag.text = tier
	$TierTag.visible = tier != ""
	$Icon.texture = icon
	$Icon.visible = icon != null
	$TitleLabel.offset_left = 48.0 if icon != null else 12.0


func _ready() -> void:
	pressed.connect(func() -> void: picked.emit(_option))
