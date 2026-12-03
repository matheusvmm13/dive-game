extends Control

## Settings. Remap capture is the one place a screen reads a raw key event.
## Every other screen uses InputMap actions.

signal volume_changed(bus: StringName, linear: float)
signal toggle_changed(name: StringName, on: bool)
signal remap_requested(action: StringName, event: InputEvent)
signal reset_keys_pressed
signal back_pressed
signal remap_captured(action: StringName, event: InputEventKey)

const _ROW := preload("res://src/ui/screens/KeyRow.tscn")

var _listening: StringName = &""


func _ready() -> void:
	$Rows.position = Vector2(40, 24)
	$KeyMap.position = Vector2(420, 24)
	$ResetKeysButton.position = Vector2(420, 620)
	$BackButton.position = Vector2(40, 660)
	$ErrorLabel.position = Vector2(40, 620)
	$ErrorLabel.size = Vector2(360, 32)
	$Rows/MasterSlider.value_changed.connect(func(v: float) -> void: volume_changed.emit(&"master", v))
	$Rows/MusicSlider.value_changed.connect(func(v: float) -> void: volume_changed.emit(&"music", v))
	$Rows/SfxSlider.value_changed.connect(func(v: float) -> void: volume_changed.emit(&"sfx", v))
	$Rows/ShakeToggle.toggled.connect(func(on: bool) -> void: toggle_changed.emit(&"screen_shake", on))
	$Rows/MotionToggle.toggled.connect(func(on: bool) -> void: toggle_changed.emit(&"motion", on))
	$ResetKeysButton.pressed.connect(func() -> void: reset_keys_pressed.emit())
	$BackButton.pressed.connect(func() -> void: back_pressed.emit())
	for action in ProfileSave.DIVE_ACTIONS:
		_add_row(action)
	for action in ProfileSave.BENCH_ACTIONS:
		_add_row(action)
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
	refresh_keys()


func show_remap_error(text: String) -> void:
	$ErrorLabel.text = text


func refresh_keys() -> void:
	for row in $KeyMap.get_children():
		if row.has_method("set_key_text"):
			row.set_key_text(_key_text(row.action_name()))


func listen_for(action: StringName) -> void:
	_listening = action
	$ErrorLabel.text = "Press a key for %s" % String(action)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cancel") and _listening == &"":
		back_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if _listening == &"" or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	remap_captured.emit(_listening, key)
	_listening = &""
	get_viewport().set_input_as_handled()


func _add_row(action: StringName) -> void:
	var row = _ROW.instantiate()
	$KeyMap.add_child(row)
	row.set_row(action, _key_text(action))
	row.key_pressed.connect(func() -> void: listen_for(row.action_name()))


func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(String(action)):
		if event is InputEventKey:
			var key := event as InputEventKey
			var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
			return OS.get_keycode_string(code)
	return "?"
