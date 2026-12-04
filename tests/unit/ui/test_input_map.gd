extends GutTest


func test_req_ui_012_remapped_key_survives_restart():
	assert_true(InputMap.has_action("flush"))
	var before := InputMap.action_get_events("flush")
	assert_eq(before.size(), 1)
	assert_eq((before[0] as InputEventKey).physical_keycode, KEY_F)
	var directory := OS.get_temp_dir().path_join("noi-input-%d" % Time.get_ticks_usec())
	var store := SaveStore.new(directory)
	var profile := ProfileData.fresh()
	var clash := InputEventKey.new()
	clash.physical_keycode = KEY_1
	assert_eq(ProfileSave.remap(profile, &"flush", clash), "Key already used by slot_1")
	var event := InputEventKey.new()
	event.physical_keycode = KEY_H
	assert_eq(ProfileSave.remap(profile, &"flush", event), "")
	assert_true(ProfileSave.save(store, profile))
	var loaded: ProfileData = ProfileSave.load(store)["profile"]
	ProfileSave.apply_input(loaded)
	var after := InputMap.action_get_events("flush")
	assert_eq(after.size(), 1)
	assert_eq((after[0] as InputEventKey).physical_keycode, KEY_H)
	InputMap.action_erase_events("flush")
	for saved in before:
		InputMap.action_add_event("flush", saved)


func test_the_legend_key_is_remappable_and_clash_checked() -> void:
	assert_true(ProfileSave.DIVE_ACTIONS.has(&"legend"))
	assert_eq(DisplayNames.ACTION_LABELS["legend"], "Legend")
	var profile := ProfileData.new()
	var clash := InputEventKey.new()
	clash.physical_keycode = KEY_L
	assert_eq(ProfileSave.remap(profile, &"flush", clash), "Key already used by legend")
