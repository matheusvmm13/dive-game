extends GutTest

const PATH := "user://test_tutorial_progress.cfg"


func before_each() -> void:
	DirAccess.remove_absolute(PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PATH)


func test_a_new_player_has_not_completed_the_tutorial():
	assert_false(TutorialProgress.new(PATH).is_completed())


func test_completion_is_remembered_by_a_later_session():
	TutorialProgress.new(PATH).mark_completed()
	assert_true(TutorialProgress.new(PATH).is_completed())


func test_reset_forgets_it():
	var progress := TutorialProgress.new(PATH)
	progress.mark_completed()
	progress.reset()
	assert_false(progress.is_completed())
	assert_false(TutorialProgress.new(PATH).is_completed())


func test_a_damaged_file_counts_as_not_completed():
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("this is [not a config")
	file.close()
	assert_false(TutorialProgress.new(PATH).is_completed())


func test_marking_twice_is_harmless():
	var progress := TutorialProgress.new(PATH)
	progress.mark_completed()
	progress.mark_completed()
	assert_true(progress.is_completed())


func test_the_default_location_is_in_the_user_directory():
	assert_true(TutorialProgress.DEFAULT_PATH.begins_with("user://"))
