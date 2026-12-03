extends Control

signal new_run_pressed(seed_text: String)
signal continue_pressed
signal codex_pressed
signal training_pressed
signal settings_pressed
signal quit_pressed


func _ready() -> void:
	$Menu.position = Vector2(480, 220)
	$Menu.custom_minimum_size = Vector2(320, 0)
	$TitleLabel.position = Vector2(480, 140)
	$StatusLabel.position = Vector2(480, 560)
	$Menu/SeedEdit.focus_mode = Control.FOCUS_NONE
	$Menu/NewRunButton.pressed.connect(_on_new_run)
	$Menu/ContinueButton.pressed.connect(func() -> void: continue_pressed.emit())
	$Menu/CodexButton.pressed.connect(func() -> void: codex_pressed.emit())
	$Menu/TrainingButton.pressed.connect(func() -> void: training_pressed.emit())
	$Menu/SettingsButton.pressed.connect(func() -> void: settings_pressed.emit())
	$Menu/QuitButton.pressed.connect(func() -> void: quit_pressed.emit())
	$Menu/ContinueButton.disabled = true
	$Menu/ContinueButton.text = "No run saved"
	$Menu/NewRunButton.focus_mode = Control.FOCUS_ALL
	$Menu/NewRunButton.grab_focus()


func show_state(model: TitleModel) -> void:
	if model == null:
		return
	$Menu/ContinueButton.disabled = not model.continue_enabled
	$Menu/ContinueButton.text = "Continue" if model.continue_enabled else model.status_line
	$StatusLabel.text = model.status_line
	$Menu/QuitButton.visible = model.quit_visible


func _on_new_run() -> void:
	new_run_pressed.emit($Menu/SeedEdit.text)
