extends Control

signal action_pressed


func _ready() -> void:
	$HeadlineLabel.position = Vector2(80, 160)
	$LedgerGauge.position = Vector2(80, 220)
	$NextStratum.position = Vector2(80, 280)
	$ActionButton.position = Vector2(80, 420)
	$ActionButton.pressed.connect(func() -> void: action_pressed.emit())
	$ActionButton.focus_mode = Control.FOCUS_ALL
	$ActionButton.grab_focus()


func show_state(model: StratumResultModel) -> void:
	if model == null:
		return
	$HeadlineLabel.text = model.headline
	$LedgerGauge.text = model.points_line
	$NextStratum/NameLabel.text = model.next_name
	$ActionButton.text = model.action_text
