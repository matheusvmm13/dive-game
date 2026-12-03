extends Control

signal entry_opened(id: StringName)
signal detail_closed
signal back_pressed


func _ready() -> void:
	$BackButton.pressed.connect(func() -> void: back_pressed.emit())
	$BackButton.focus_mode = Control.FOCUS_ALL
	$BackButton.grab_focus()


func show_state(model: CodexModel) -> void:
	if model == null:
		return
	$ProgressLabel.text = model.progress_line
	var any := false
	for id in model.entries:
		var row: Dictionary = model.entries[id]
		if bool(row.get("found", false)):
			any = true
			break
	$EmptyLabel.visible = not any
