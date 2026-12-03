extends Control

signal resume_pressed
signal settings_pressed
signal quit_confirmed


func _ready() -> void:
	position = Vector2(440, 180)
	$InfoLabel.position = Vector2(0, 0)
	$ResumeButton.position = Vector2(0, 48)
	$SettingsButton.position = Vector2(0, 96)
	$QuitButton.position = Vector2(0, 144)
	$ResumeButton.custom_minimum_size = Vector2(280, 0)
	$SettingsButton.custom_minimum_size = Vector2(280, 0)
	$QuitButton.custom_minimum_size = Vector2(280, 0)
	$ResumeButton.pressed.connect(func() -> void: resume_pressed.emit())
	$SettingsButton.pressed.connect(func() -> void: settings_pressed.emit())
	$QuitButton.pressed.connect(_ask_quit)
	$ConfirmQuit.confirmed.connect(func() -> void: quit_confirmed.emit())
	$ConfirmQuit.dialog_text = "The game saves. This dive restarts from its start."
	$ResumeButton.focus_mode = Control.FOCUS_ALL
	$ResumeButton.grab_focus()


func show_state(model: PauseModel) -> void:
	if model == null:
		return
	$InfoLabel.text = model.info_line


func _ask_quit() -> void:
	$ConfirmQuit.popup_centered()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cancel"):
		resume_pressed.emit()
		get_viewport().set_input_as_handled()
