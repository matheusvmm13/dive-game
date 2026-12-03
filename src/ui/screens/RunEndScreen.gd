extends Control

signal pick_spent(tool_id: StringName)
signal done_pressed


func _ready() -> void:
	$HeadlineLabel.position = Vector2(80, 160)
	$SeedLabel.position = Vector2(80, 220)
	$Picks.position = Vector2(80, 280)
	$DoneButton.position = Vector2(80, 420)
	$DoneButton.pressed.connect(func() -> void: done_pressed.emit())
	$DoneButton.focus_mode = Control.FOCUS_ALL
	$DoneButton.grab_focus()


func show_state(model: RunEndModel) -> void:
	if model == null:
		return
	$SeedLabel.text = model.seed_text
	$HeadlineLabel.text = model.headline
	$Picks/PicksLabel.text = "Archive Picks: %d" % model.picks_unspent
