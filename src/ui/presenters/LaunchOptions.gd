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


## Which scripted lesson to start with (0: a normal level). A first launch begins
## the lessons where the player left off; `--tutorial` forces them (from lesson 1, or
## `--tutorial-level=N`); `--no-tutorial`, `--seed` and `--demo` skip them.
func tutorial_lesson(progress: TutorialProgress) -> int:
	var forced: Variant = arg("--tutorial-level")
	if forced != null:
		return clampi(int(forced), 1, TutorialCampaign.LEVEL_COUNT)
	if arg("--tutorial") != null or arg("--tutorial-shots") != null or arg("--lessons-shots") != null:
		return 1
	if arg("--no-tutorial") != null or arg("--seed") != null or arg("--demo") != null or arg("--polish-shots") != null or arg("--salvage-shots") != null or arg("--ledger-shots") != null or arg("--stage-shots") != null:
		return 0
	if progress == null:
		return 1
	return 0 if progress.is_completed() else progress.next_level()


func seed_value(default_seed: int) -> int:
	var seed_arg: Variant = arg("--seed")
	return int(seed_arg) if seed_arg != null else default_seed


## Automated demo and screenshot drivers must never overwrite the player's saved
## tutorial progress in `user://tutorial.cfg`.
func is_automated() -> bool:
	return arg("--demo") != null \
		or arg("--tutorial-shots") != null \
		or arg("--lessons-shots") != null \
		or arg("--polish-shots") != null \
		or arg("--salvage-shots") != null \
		or arg("--ledger-shots") != null \
		or arg("--stage-shots") != null


## Demos and screenshot tours skip the level brief (a tour can force one still).
func skips_brief() -> bool:
	for flag in ["--demo", "--shots", "--polish-shots", "--salvage-shots", "--ledger-shots", "--stage-shots", "--tutorial-shots", "--lessons-shots"]:
		if arg(flag) != null:
			return true
	return false


static func _find(args: PackedStringArray, name: String) -> Variant:
	for entry in args:
		if entry == name:
			return true
		if entry.begins_with(name + "="):
			return entry.get_slice("=", 1)
	return null
