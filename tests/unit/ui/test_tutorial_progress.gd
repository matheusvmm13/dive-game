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


func test_a_new_player_starts_at_lesson_one():
	var progress := TutorialProgress.new(PATH)
	assert_eq(progress.levels_done(), 0)
	assert_eq(progress.next_level(), 1)


func test_finished_lessons_are_remembered_and_never_go_backwards():
	var progress := TutorialProgress.new(PATH)
	progress.mark_level_done(2)
	assert_eq(TutorialProgress.new(PATH).levels_done(), 2)
	assert_eq(TutorialProgress.new(PATH).next_level(), 3)
	progress.mark_level_done(1)
	assert_eq(progress.levels_done(), 2)
	assert_false(progress.is_completed())


func test_finishing_the_last_lesson_completes_the_tutorial():
	var progress := TutorialProgress.new(PATH)
	progress.mark_level_done(TutorialCampaign.LEVEL_COUNT)
	assert_true(progress.is_completed())
	assert_eq(progress.next_level(), TutorialCampaign.LEVEL_COUNT)


func test_a_flag_written_by_the_first_tutorial_still_counts_as_completed():
	var config := ConfigFile.new()
	config.set_value("tutorial", "completed", true)
	config.save(PATH)
	assert_true(TutorialProgress.new(PATH).is_completed())


func test_reset_also_forgets_the_finished_lessons():
	var progress := TutorialProgress.new(PATH)
	progress.mark_level_done(3)
	progress.reset()
	assert_eq(progress.levels_done(), 0)


func test_req_run_008_training_does_not_touch_the_codex():
	var training := GameSession.new(1)
	training.start_tutorial(2)
	_surface_relic(training)
	assert_true(training.run.state.training)
	assert_false(training.run.state.codex.found_relics["usb_stick"])
	var profile := ProfileData.fresh()
	assert_eq(ArchivePicks.bank_discoveries(profile, training.run.state), 0)
	assert_eq(profile.archive_picks_unspent, 0)
	assert_false(profile.codex_relics["usb_stick"]["found"])

	var normal := GameSession.new(1)
	_surface_relic(normal)
	assert_false(normal.run.state.training)
	assert_true(normal.run.state.codex.found_relics["usb_stick"])
	assert_eq(ArchivePicks.bank_discoveries(profile, normal.run.state), 0, "one type is not yet a pick")
	assert_true(profile.codex_relics["usb_stick"]["found"])
	assert_eq(profile.archive_picks_unspent, 0, "one new type waits in the carry")
	assert_eq(profile.relic_types_carry, 1)


func _surface_relic(session: GameSession) -> void:
	var relic := Treasure.of_dots(1, 2)
	relic.relic_id = "usb_stick"
	session.resolver().carried.append(relic)
	session.resolver().extracted = true
	session.finish_dive_if_over()
