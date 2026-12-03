extends Control

## Settings. Remap capture is the one place a screen reads a raw key event.
## Every other screen uses InputMap actions.

signal volume_changed(bus: StringName, linear: float)
signal toggle_changed(name: StringName, on: bool)
signal remap_requested(action: StringName, event: InputEvent)
signal reset_keys_pressed
signal back_pressed
signal remap_captured(action: StringName, event: InputEventKey)

var _listening: StringName = &""


func _ready() -> void:
	$Rows/MasterSlider.value_changed.connect(func(v: float) -> void: volume_changed.emit(&"master", v))
	$Rows/MusicSlider.value_changed.connect(func(v: float) -> void: volume_changed.emit(&"music", v))
	$Rows/SfxSlider.value_changed.connect(func(v: float) -> void: volume_changed.emit(&"sfx", v))
	$Rows/ShakeToggle.toggled.connect(func(on: bool) -> void: toggle_changed.emit(&"screen_shake", on))
	$Rows/MotionToggle.toggled.connect(func(on: bool) -> void: toggle_changed.emit(&"motion", on))
	$ResetKeysButton.pressed.connect(func() -> void: reset_keys_pressed.emit())
	$BackButton.pressed.connect(func() -> void: back_pressed.emit())
	$BackButton.focus_mode = Control.FOCUS_ALL
	$BackButton.grab_focus()


func show_state(model: SettingsModel) -> void:
	if model == null:
		return
	$Rows/MasterSlider.value = model.master
	$Rows/MusicSlider.value = model.music
	$Rows/SfxSlider.value = model.sfx
	$Rows/ShakeToggle.button_pressed = model.screen_shake
	$Rows/MotionToggle.button_pressed = model.motion
	$ErrorLabel.text = model.error_line


func show_remap_error(text: String) -> void:
	$ErrorLabel.text = text


func listen_for(action: StringName) -> void:
	_listening = action


func _unhandled_input(event: InputEvent) -> void:
	if _listening == &"" or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	remap_captured.emit(_listening, key)
	_listening = &""
	get_viewport().set_input_as_handled()
