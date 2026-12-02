class_name LaunchOptions
extends RefCounted

## Command-line launch options parsed from Godot's user args (after `--`) with a
## fallback to engine cmdline args so flags like `--tutorial` work even when `--`
## is omitted. Pure and scene-free so every launch path can be unit-tested.

var user_args: PackedStringArray
var cmdline_args: PackedStringArray


static func from_args(user: PackedStringArray, cmdline: PackedStringArray = PackedStringArray()) -> LaunchOptions:
	var options := LaunchOptions.new()
	options.user_args = user
	options.cmdline_args = cmdline
	return options


static func from_os() -> LaunchOptions:
	return from_args(OS.get_cmdline_user_args(), OS.get_cmdline_args())


## `--name=value` gives the value, a bare `--name` gives true, absent gives `fallback`.
func arg(name: String, fallback: Variant = null) -> Variant:
	var from_user: Variant = _find(user_args, name)
	if from_user != null:
		return from_user
	var from_cmdline: Variant = _find(cmdline_args, name)
	if from_cmdline != null:
		return from_cmdline
	return fallback


## Which scripted lesson to start with. 0 opens a normal run in the legacy shell
## (the Title screen arrives in M3). Lesson 1 runs on a first launch only.
## `--tutorial` forces lesson 1, `--tutorial-level=N` forces that lesson,
## and `--no-tutorial`, `--seed` and `--demo` skip them.
func tutorial_lesson(progress: TutorialProgress) -> int:
	var forced: Variant = arg("--tutorial-level")
	if forced != null:
		return clampi(int(forced), 1, TutorialCampaign.LEVEL_COUNT)
	if arg("--tutorial") != null:
		return 1
	if arg("--no-tutorial") != null or arg("--seed") != null or arg("--demo") != null:
		return 0
	if progress == null:
		return 1
	if progress.is_completed() or progress.levels_done() > 0:
		return 0
	return 1


## Lessons 2-4 (and a replay of lesson 1) start from Training, not from the next launch.
## Any lesson can be skipped with TutorialProgress.mark_completed.
func training_lesson(lesson: int) -> int:
	return clampi(lesson, 1, TutorialCampaign.LEVEL_COUNT)


## `--level=res://path/to/level.tscn`: play that painted level scene in the Lesson 1 shell.
func level_path() -> String:
	var value: Variant = arg("--level")
	return str(value) if value != null and value is String else ""


func seed_value(default_seed: int) -> int:
	var seed_arg: Variant = arg("--seed")
	return int(seed_arg) if seed_arg != null else default_seed


## Automated demo runs must never overwrite the player's saved tutorial progress in
## `user://tutorial.cfg`.
func is_automated() -> bool:
	return arg("--demo") != null


## Demo runs skip the level brief.
func skips_brief() -> bool:
	return arg("--demo") != null or arg("--shots") != null


static func _find(args: PackedStringArray, name: String) -> Variant:
	for entry in args:
		if entry == name:
			return true
		if entry.begins_with(name + "="):
			return entry.get_slice("=", 1)
	return null
