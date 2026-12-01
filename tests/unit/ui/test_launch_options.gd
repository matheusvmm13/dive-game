extends GutTest

const PATH := "user://test_launch_options.cfg"

var _progress: TutorialProgress


func before_each() -> void:
	DirAccess.remove_absolute(PATH)
	_progress = TutorialProgress.new(PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PATH)


func test_tutorial_flag_after_double_dash_starts_lesson_one_even_when_completed():
	_progress.mark_completed()
	var options := LaunchOptions.from_args(PackedStringArray(["--tutorial"]))
	assert_eq(options.tutorial_lesson(_progress), 1)


func test_tutorial_flag_without_double_dash_also_starts_lesson_one():
	_progress.mark_completed()
	var options := LaunchOptions.from_args(PackedStringArray(), PackedStringArray(["res://src/ui/Main.tscn", "--tutorial"]))
	assert_eq(options.tutorial_lesson(_progress), 1)


func test_tutorial_level_picks_and_clamps_the_requested_lesson():
	_progress.mark_completed()
	var from_user := LaunchOptions.from_args(PackedStringArray(["--tutorial-level=3"]))
	assert_eq(from_user.tutorial_lesson(_progress), 3)
	var from_cmdline := LaunchOptions.from_args(PackedStringArray(), PackedStringArray(["--tutorial-level=99"]))
	assert_eq(from_cmdline.tutorial_lesson(_progress), TutorialCampaign.LEVEL_COUNT)


func test_user_args_take_precedence_over_engine_cmdline_args():
	var options := LaunchOptions.from_args(PackedStringArray(["--tutorial-level=2"]), PackedStringArray(["--tutorial-level=4"]))
	assert_eq(options.tutorial_lesson(_progress), 2)


func test_first_launch_with_no_flags_starts_at_lesson_one():
	var options := LaunchOptions.from_args(PackedStringArray())
	assert_eq(options.tutorial_lesson(_progress), 1)


func test_completed_progress_with_no_flags_starts_a_normal_level():
	_progress.mark_completed()
	var options := LaunchOptions.from_args(PackedStringArray())
	assert_eq(options.tutorial_lesson(_progress), 0)


func test_no_tutorial_and_seed_flags_skip_lessons():
	assert_eq(LaunchOptions.from_args(PackedStringArray(["--no-tutorial"])).tutorial_lesson(_progress), 0)
	assert_eq(LaunchOptions.from_args(PackedStringArray(["--seed=7"])).tutorial_lesson(_progress), 0)
	assert_eq(LaunchOptions.from_args(PackedStringArray(["--demo"])).tutorial_lesson(_progress), 0)


func test_tutorial_overrides_seed_when_both_are_passed():
	var options := LaunchOptions.from_args(PackedStringArray(["--seed=7", "--tutorial"]))
	assert_eq(options.tutorial_lesson(_progress), 1)


func test_seed_value_parses_from_user_or_cmdline_args_and_falls_back():
	assert_eq(LaunchOptions.from_args(PackedStringArray(["--seed=42"])).seed_value(9), 42)
	assert_eq(LaunchOptions.from_args(PackedStringArray(), PackedStringArray(["--seed=19"])).seed_value(9), 19)
	assert_eq(LaunchOptions.from_args(PackedStringArray()).seed_value(9), 9)


func test_shot_drivers_and_demo_are_marked_automated_so_they_do_not_save_progress():
	assert_false(LaunchOptions.from_args(PackedStringArray(["--tutorial"])).is_automated())
	assert_true(LaunchOptions.from_args(PackedStringArray(["--tutorial-shots=/tmp/a"])).is_automated())
	assert_true(LaunchOptions.from_args(PackedStringArray(["--lessons-shots=/tmp/a"])).is_automated())
	assert_true(LaunchOptions.from_args(PackedStringArray(["--polish-shots=/tmp/a"])).is_automated())
	assert_true(LaunchOptions.from_args(PackedStringArray(["--salvage-shots=/tmp/a"])).is_automated())
	assert_true(LaunchOptions.from_args(PackedStringArray(["--demo"])).is_automated())
