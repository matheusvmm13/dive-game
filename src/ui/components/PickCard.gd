extends Button

signal picked(option: int)

const TEXT_GUTTER_WITH_ICON := 48.0
const TEXT_GUTTER_PLAIN := 12.0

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
	$TitleLabel.offset_left = TEXT_GUTTER_WITH_ICON if icon != null else TEXT_GUTTER_PLAIN


func _ready() -> void:
	pressed.connect(func() -> void: picked.emit(_option))
