class_name TutorialProgress
extends RefCounted

## The "tutorial completed" flag: one key in a small config file in the user
## directory. A missing or damaged file just means the tutorial has not been seen.

const DEFAULT_PATH := "user://tutorial.cfg"
const SECTION := "tutorial"
const KEY := "completed"

var path: String


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path


func is_completed() -> bool:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	return bool(config.get_value(SECTION, KEY, false))


func mark_completed() -> void:
	_write(true)


func reset() -> void:
	_write(false)


func _write(value: bool) -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, KEY, value)
	config.save(path)
