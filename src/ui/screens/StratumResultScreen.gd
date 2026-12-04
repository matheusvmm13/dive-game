extends Control

signal action_pressed


func _ready() -> void:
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
