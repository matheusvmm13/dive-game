extends Control

## Settings. Remap capture is the one place a screen reads a raw key event.
## Every other screen uses InputMap actions.

signal remap_captured(action: StringName, event: InputEventKey)

var _listening: StringName = &""


func show_state(model: SettingsModel) -> void:
	if model == null:
		return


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
