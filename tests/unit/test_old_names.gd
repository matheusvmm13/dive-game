extends GutTest

const OLD_NAMES := [
	"Gadget", "Workbench", "MeltTray", "LevelConfig", "is_ruin_stack",
	"SPARE_O2_CANISTER", "batteries", "research_points",
]


func _gd_files(dir_path: String, found: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir_path):
		_gd_files(dir_path.path_join(sub), found)
	for file_name in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(".gd"):
			found.append(dir_path.path_join(file_name))


func test_no_script_in_src_uses_an_old_name() -> void:
	var files: Array[String] = []
	_gd_files("res://src", files)
	assert_gt(files.size(), 0)
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		for old_name in OLD_NAMES:
			assert_false(text.contains(old_name), "%s still uses %s" % [path, old_name])
