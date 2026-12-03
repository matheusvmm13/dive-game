extends Control

signal resume_pressed
signal settings_pressed
signal quit_confirmed


func _ready() -> void:
	$ResumeButton.pressed.connect(func() -> void: resume_pressed.emit())
	$SettingsButton.pressed.connect(func() -> void: settings_pressed.emit())
	$QuitButton.pressed.connect(_ask_quit)
	$ConfirmQuit.confirmed.connect(func() -> void: quit_confirmed.emit())
	$ResumeButton.focus_mode = Control.FOCUS_ALL
	$ResumeButton.grab_focus()


func show_state(model: PauseModel) -> void:
	if model == null:
		return
	$InfoLabel.text = model.info_line


func _ask_quit() -> void:
	$ConfirmQuit.popup_centered()
