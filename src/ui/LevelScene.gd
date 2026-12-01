@tool
class_name LevelScene
extends Node2D

## Root of an authored level scene (see tools/LevelPaint.tscn). The children are two
## TileMapLayers on the shared trench TileSet: "Path" (the swim column, x = 0) and
## "Walls" (terrain beside it). `data` holds the non-tile fields: dives, quota, belt and
## backdrop layers. The editor shows a yellow warning triangle on this node while the
## level has problems; pressing F6 on the scene plays it in the Lesson 1 shell.

const SHELL_SCENE := "res://src/ui/tutorial/TutorialLesson1.tscn"

@export var data: LevelData:
	set(value):
		data = value
		update_configuration_warnings()


func _ready() -> void:
	if Engine.is_editor_hint():
		for layer_name in [LevelReader.PATH_NODE, LevelReader.WALLS_NODE]:
			var layer := get_node_or_null(layer_name) as TileMapLayer
			if layer != null and not layer.changed.is_connected(update_configuration_warnings):
				layer.changed.connect(update_configuration_warnings)
		return
	if get_tree().current_scene == self:
		LevelCatalog.preview_path = scene_file_path
		get_tree().change_scene_to_file.call_deferred(SHELL_SCENE)


func bake() -> LevelData:
	return LevelReader.read_root(self)


func _get_configuration_warnings() -> PackedStringArray:
	var baked := bake()
	if baked == null:
		return PackedStringArray(["Add a TileMapLayer child named Path."])
	return baked.problems()
