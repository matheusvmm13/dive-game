extends GutTest

func _temp_dir() -> String:
	var path := OS.get_temp_dir().path_join("noi-settings-%d-%d" % [Time.get_ticks_usec(), randi()])
	DirAccess.make_dir_recursive_absolute(path)
	return path


func after_each() -> void:
	MotionSetting.enabled = true
	MotionSetting.shake_enabled = true


func test_req_audio_005_volumes_persist_in_profile():
	var directory := _temp_dir()
	var store := SaveStore.new(directory)
	var profile: ProfileData = ProfileSave.load(store)["profile"]
	profile.settings["master"] = 0.8
	profile.settings["music"] = 0.35
	profile.settings["sfx"] = 0.6
	assert_true(ProfileSave.save(store, profile))
	var again: ProfileData = ProfileSave.load(SaveStore.new(directory))["profile"]
	assert_almost_eq(float(again.settings["master"]), 0.8, 0.0001)
	assert_almost_eq(float(again.settings["music"]), 0.35, 0.0001)
	assert_almost_eq(float(again.settings["sfx"]), 0.6, 0.0001)


func test_req_ui_015_motion_and_shake_toggles_stop_effects():
	MotionSetting.enabled = true
	MotionSetting.shake_enabled = true
	assert_true(MotionSetting.shakes())
	assert_gt(JuiceTable.shake_px(JuiceTable.CORAL_SMASH), 0.0)
	MotionSetting.shake_enabled = false
	assert_false(MotionSetting.shakes(), "the shake toggle stops the shake")
	assert_true(MotionSetting.enabled, "and leaves the motion alone")
	MotionSetting.shake_enabled = true
	MotionSetting.enabled = false
	assert_false(MotionSetting.shakes(), "motion off stops the shake too")


func test_the_toggles_are_saved_in_the_profile_settings():
	var directory := _temp_dir()
	var store := SaveStore.new(directory)
	var profile: ProfileData = ProfileSave.load(store)["profile"]
	profile.settings["motion"] = false
	profile.settings["screen_shake"] = false
	assert_true(ProfileSave.save(store, profile))
	var again: ProfileData = ProfileSave.load(SaveStore.new(directory))["profile"]
	assert_false(bool(again.settings["motion"]))
	assert_false(bool(again.settings["screen_shake"]))
