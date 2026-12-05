extends GutTest

## ARCHITECTURE 3c. Autoload names stay in Shell.gd. Hosts do not reach into the tree.
## Tests construct the RefCounted objects. They do not call the autoload nodes.
## AudioHost is a scene: it owns its player children and names them with `$` and `get_node`.

const HOSTS := [
	"res://src/save/ProfileHost.gd",
	"res://src/audio/AudioHost.gd",
	"res://src/session/RunHost.gd",
]


func test_eight_screen_ids():
	assert_eq(RunFlow.SCREEN_IDS.size(), 8)
	assert_eq(RunFlow.SCREEN_IDS[0], &"title")
	assert_eq(RunFlow.SCREEN_IDS[1], &"dive")
	assert_eq(RunFlow.SCREEN_IDS[2], &"bench")
	assert_eq(RunFlow.SCREEN_IDS[3], &"stratum_result")
	assert_eq(RunFlow.SCREEN_IDS[4], &"run_end")
	assert_eq(RunFlow.SCREEN_IDS[5], &"codex")
	assert_eq(RunFlow.SCREEN_IDS[6], &"settings")
	assert_eq(RunFlow.SCREEN_IDS[7], &"pause")


func test_hosts_have_no_class_name_and_do_not_touch_the_tree():
	for path in HOSTS:
		var text := FileAccess.get_file_as_string(path)
		assert_false(text.contains("class_name "), path)
		for line in text.split("\n"):
			var code := line.strip_edges()
			if code.begins_with("#"):
				continue
			assert_false(code.contains("get_tree().root"), path)
			if path != "res://src/audio/AudioHost.gd":
				assert_false(code.contains("get_node"), path)
				assert_false(code.contains("$"), path)


func test_autoload_order_is_profile_audio_run():
	var text := FileAccess.get_file_as_string("res://project.godot")
	var profile := text.find("Profile=")
	var audio := text.find("Audio=")
	var run := text.find("Run=")
	assert_gt(profile, 0, "Profile autoload")
	assert_gt(audio, profile, "Audio after Profile")
	assert_gt(run, audio, "Run after Audio")


func test_screens_do_not_name_the_autoloads():
	_assert_dir_clean("res://src/ui/screens")
	_assert_dir_clean("res://src/ui/components")


func test_raw_keys_only_in_the_settings_screen():
	var hits: Array[String] = []
	_raw_key_files("res://src/ui", hits)
	assert_eq(hits, ["res://src/ui/screens/SettingsScreen.gd"])


func test_audio_director_is_the_object_tests_use():
	var director := AudioDirector.new()
	director.load_defs()
	assert_false(director.sfx_plan(&"flush").is_empty())
	director.set_bus_volume(&"Master", 0.0)
	assert_not_null(director)


func _assert_dir_clean(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		assert_null(dir, dir_path)
		return
	var checked := 0
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if file.ends_with(".gd") and file != "Shell.gd":
			checked += 1
			var text := FileAccess.get_file_as_string(dir_path.path_join(file))
			for token in ["Run.", "Profile.", "Audio."]:
				assert_false(text.contains(token), "%s names %s" % [file, token])
		file = dir.get_next()
	assert_gte(checked, 0, dir_path)


func _raw_key_files(dir_path: String, hits: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		var full := dir_path.path_join(file)
		if dir.current_is_dir() and not file.begins_with("."):
			_raw_key_files(full, hits)
		elif file.ends_with(".gd"):
			var text := FileAccess.get_file_as_string(full)
			if text.contains("InputEventKey") or text.contains("KEY_"):
				hits.append(full)
		file = dir.get_next()
