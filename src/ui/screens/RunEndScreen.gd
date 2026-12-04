extends Control

signal pick_spent(tool_id: StringName)
signal done_pressed


func _ready() -> void:
	$DoneButton.pressed.connect(func() -> void: done_pressed.emit())
	$DoneButton.focus_mode = Control.FOCUS_ALL
	$DoneButton.grab_focus()


func show_state(model: RunEndModel) -> void:
	if model == null:
		return
	$SeedLabel.text = model.seed_text
	$HeadlineLabel.text = model.headline.to_upper()
	$Summary/StratumLine.text = model.stratum_line
	$Summary/PointsLine.text = model.points_line
	$Picks/PicksLabel.text = "Archive Picks: %d" % model.picks_unspent
	$Picks/SourceLabel.text = model.picks_line if model.picks_line != "" else ("Spend them on a tool at the next run" if model.picks_unspent > 0 else "No Archive Picks this run")
	$WarningLabel.text = model.warning
