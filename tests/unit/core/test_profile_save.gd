extends GutTest


func test_req_save_004_profile_survives_restart_roundtrip():
	var directory := _temp_dir()
	var tutorial := TutorialProgress.new(directory.path_join("tutorial.cfg"))
	tutorial.mark_level_done(2)
	tutorial.mark_completed()
	var store := SaveStore.new(directory)
	var first := ProfileSave.load(store, tutorial)
	assert_true(first["ok"])
	var profile: ProfileData = first["profile"]
	assert_true(profile.training_done)
	assert_eq(profile.lessons_done, 2)
	assert_eq(profile.unlocked_tools, ToolUnlocks.fresh())
	assert_eq(profile.archive_picks_unspent, 0)
	assert_eq(profile.relic_types_carry, 0)
	assert_false(profile.first_clear["stratum_3"])
	assert_false(profile.first_clear["stratum_5"])
	tutorial.reset()
	var again := ProfileSave.load(store, tutorial)
	assert_true(again["profile"].training_done, "the cfg is read once")
	assert_eq(again["profile"].lessons_done, 2)

	profile.codex_relics["usb_stick"] = {"found": true, "new": true}
	profile.codex_strata["shallows"] = {"found": true, "new": false}
	profile.unlocked_tools = ToolUnlocks.fresh()
	profile.unlocked_tools.append(Tools.PING)
	profile.archive_picks_unspent = 4
	profile.relic_types_carry = 1
	profile.first_clear = {"stratum_3": true, "stratum_5": false}
	profile.settings = {
		"master": 0.5,
		"music": 0.25,
		"sfx": 0.75,
		"screen_shake": false,
		"motion": true,
	}
	profile.input_map = {"move_down": [{"type": "key", "keycode": 83}]}
	assert_true(ProfileSave.save(store, profile))

	var loaded: ProfileData = ProfileSave.load(SaveStore.new(directory))["profile"]
	assert_eq(typeof(loaded.archive_picks_unspent), TYPE_INT)
	assert_eq(loaded.archive_picks_unspent, 4)
	assert_eq(typeof(loaded.relic_types_carry), TYPE_INT)
	assert_eq(loaded.relic_types_carry, 1)
	assert_true(loaded.codex_relics["usb_stick"]["found"])
	assert_true(loaded.codex_relics["usb_stick"]["new"])
	assert_false(loaded.codex_relics["ipod"]["found"])
	assert_true(loaded.codex_strata["shallows"]["found"])
	assert_false(loaded.codex_strata["shallows"]["new"])
	assert_eq(loaded.unlocked_tools.size(), 4)
	assert_true(loaded.unlocked_tools.has(Tools.PING))
	assert_true(loaded.first_clear["stratum_3"])
	assert_false(loaded.first_clear["stratum_5"])
	assert_true(loaded.training_done)
	assert_eq(loaded.lessons_done, 2)
	assert_almost_eq(loaded.settings["master"], 0.5, 0.001)
	assert_almost_eq(loaded.settings["music"], 0.25, 0.001)
	assert_almost_eq(loaded.settings["sfx"], 0.75, 0.001)
	assert_false(loaded.settings["screen_shake"])
	assert_true(loaded.settings["motion"])
	assert_eq(typeof(loaded.input_map["move_down"][0]["keycode"]), TYPE_INT)
	assert_eq(loaded.input_map["move_down"][0]["keycode"], 83)


func test_req_save_005_broken_save_shows_error_state():
	var directory := _temp_dir()
	var store := SaveStore.new(directory)
	_write(directory, "profile.json", "{not json")
	var broken := ProfileSave.load(store)
	assert_engine_error("Expected key")
	assert_false(broken["ok"])
	assert_eq(broken["error"], "corrupt")
	assert_eq(broken["message"], ProfileSave.CORRUPT_MESSAGE)
	assert_false(broken["continue_enabled"])
	assert_true(broken["new_run_enabled"])
	assert_null(broken["profile"])
	assert_true(store.quarantined("profile"))
	assert_false(store.exists("profile"))
	var still := ProfileSave.load(store)
	assert_false(still["ok"], "a quarantined profile is not replaced until New Run")
	assert_false(store.exists("profile"))

	var created := ProfileSave.start_new(store)
	assert_eq(created.unlocked_tools, ToolUnlocks.fresh())
	assert_true(ProfileSave.load(store)["ok"])
	assert_true(store.quarantined("profile"))

	var missing := ProfileData.fresh().to_dict()
	missing.erase("codex_relics")
	_write(directory, "profile.json", JSON.stringify(missing))
	var shapeless := ProfileSave.load(store)
	assert_false(shapeless["ok"])
	assert_eq(shapeless["error"], "corrupt")
	assert_false(store.exists("profile"))

	ProfileSave.start_new(store)
	var newer := ProfileData.fresh().to_dict()
	newer["version"] = 2
	_write(directory, "profile.json", JSON.stringify(newer))
	var ahead := ProfileSave.load(store)
	assert_false(ahead["ok"])
	assert_eq(ahead["error"], "newer")
	assert_eq(ahead["message"], ProfileSave.NEWER_MESSAGE)
	assert_false(ahead["continue_enabled"])
	assert_true(store.exists("profile"))
	var kept := store.read_document("profile")
	assert_false(kept["ok"])
	assert_eq(kept["error"], "newer")

	_write(directory, "run.json", "{")
	var run_saved := store.read_document("run")
	assert_engine_error("Expected '}'")
	assert_false(run_saved["ok"])
	assert_eq(run_saved["error"], "corrupt")
	assert_true(store.quarantined("run"))
	assert_false(store.exists("run"))


func _write(directory: String, file_name: String, text: String) -> void:
	var file := FileAccess.open(directory.path_join(file_name), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _temp_dir() -> String:
	var path := OS.get_temp_dir().path_join("noi-profile-%d-%d" % [Time.get_ticks_usec(), randi()])
	DirAccess.make_dir_recursive_absolute(path)
	return path
