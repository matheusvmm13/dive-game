class_name TutorialProgress
extends RefCounted

## What the player has learned, saved in a small config file in the user directory:
## how many scripted lessons are finished and whether the whole tutorial is done
## (finished, or skipped). A missing or damaged file just means "not seen yet".

const DEFAULT_PATH := "user://tutorial.cfg"
const SECTION := "tutorial"
const KEY_COMPLETED := "completed"
const KEY_LEVELS := "levels_done"

var path: String


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path


func is_completed() -> bool:
	var config := _load()
	return bool(config.get_value(SECTION, KEY_COMPLETED, false)) or levels_done() >= TutorialCampaign.LEVEL_COUNT


func levels_done() -> int:
	return int(_load().get_value(SECTION, KEY_LEVELS, 0))


## The lesson a new launch should start with.
func next_level() -> int:
	return clampi(levels_done() + 1, 1, TutorialCampaign.LEVEL_COUNT)


## Lessons are won in order; finishing an earlier one again never moves this back.
func mark_level_done(level_number: int) -> void:
	var config := _load()
	var done := maxi(levels_done(), level_number)
	config.set_value(SECTION, KEY_LEVELS, done)
	if done >= TutorialCampaign.LEVEL_COUNT:
		config.set_value(SECTION, KEY_COMPLETED, true)
	config.save(path)


## Skipped or finished: later launches go straight to a normal level.
func mark_completed() -> void:
	var config := _load()
	config.set_value(SECTION, KEY_COMPLETED, true)
	config.save(path)


func reset() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, KEY_COMPLETED, false)
	config.set_value(SECTION, KEY_LEVELS, 0)
	config.save(path)


func _load() -> ConfigFile:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return ConfigFile.new()
	return config
