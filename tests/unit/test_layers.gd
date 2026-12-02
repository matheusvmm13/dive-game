extends GutTest

## Layer guard for src/core (ARCHITECTURE.md section 3k): core scripts hold rules only.
## No engine node base, no resource loading and no Resource type.

const CORE_DIR := "res://src/core"

const NODE_BASES := [
	"Node", "Node2D", "Node3D", "Control", "CanvasItem", "CanvasLayer", "Container",
	"Resource", "Sprite2D", "TileMapLayer", "Label", "Button", "Panel", "Window", "Viewport",
]


func _core_scripts(dir: String = CORE_DIR) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir + "/" + file)
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_core_scripts(dir + "/" + sub))
	return found


func _code_lines(path: String) -> PackedStringArray:
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			lines.append(line)
	return lines


func _offenders(pattern: String) -> PackedStringArray:
	var regex := RegEx.create_from_string(pattern)
	var hits := PackedStringArray()
	for path in _core_scripts():
		var lines := _code_lines(path)
		for i in lines.size():
			if regex.search(lines[i]) != null:
				hits.append("%s: %s" % [path, lines[i].strip_edges()])
	return hits


func test_core_has_scripts_to_check():
	assert_gt(_core_scripts().size(), 20)


func test_no_core_script_extends_an_engine_node_or_resource_class():
	var pattern := "^\\s*extends\\s+(%s)\\b" % "|".join(NODE_BASES)
	assert_eq(_offenders(pattern), PackedStringArray(), "core scripts with a node or resource base")


func test_no_core_script_loads_files_or_names_the_resource_type():
	assert_eq(_offenders("\\b(load|preload)\\("), PackedStringArray(), "load( or preload( in core")
	assert_eq(_offenders("\\bResource\\b"), PackedStringArray(), "Resource in core")


func test_the_project_is_named_no_oxygen_included():
	assert_eq(ProjectSettings.get_setting("application/config/name"), "No Oxygen Included")
