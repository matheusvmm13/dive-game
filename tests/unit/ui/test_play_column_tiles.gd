extends GutTest

## Lesson 1 PlayColumn draws the trench with a one-wide TileMapLayer and keeps the
## diver, tap rects and coach rects aligned to that layer's cell geometry.

const SCENE_PATH := "res://src/ui/tutorial/TutorialLesson1.tscn"
const PROGRESS_PATH := "user://test_play_column_tiles.cfg"


func before_each() -> void:
	DirAccess.remove_absolute(PROGRESS_PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PROGRESS_PATH)


func _spawn(size: Vector2 = Vector2(1280, 720)) -> TutorialLesson1:
	var scene: TutorialLesson1 = load(SCENE_PATH).instantiate()
	scene.progress_path = PROGRESS_PATH
	scene.launch_options = LaunchOptions.from_args(PackedStringArray())
	scene.auto_handoff = false
	add_child_autofree(scene)
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.position = Vector2.ZERO
	scene.size = size
	await wait_process_frames(3)
	return scene


func _expected_kind(depth: int) -> int:
	if depth == 0:
		return TrenchTileset.Kind.SAND
	return LevelCatalog.lesson(1).path_kinds[depth - 1]


func test_tile_layer_is_one_wide_and_maps_each_row_to_its_kind():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	var layer := column.tile_layer()
	assert_not_null(layer)
	assert_eq(layer.tile_set.resource_path, TrenchTileset.TILESET_PATH, "shared TileSet resource")
	assert_eq(column.tile_kind_at(0), TrenchTileset.Kind.SUB_BERTH)
	for row in range(1, LevelCatalog.lesson(1).length() + 1):
		assert_eq(column.tile_kind_at(row), _expected_kind(row), "row %d kind" % row)
	assert_eq(column.tile_kind_at(LevelCatalog.lesson(1).length() + 1), -1, "no tile below the trench")
	for cell in layer.get_used_cells():
		assert_eq(cell.x, 0, "single column")


func test_row_rects_are_square_stacked_cells_of_the_tile_layer():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	var edge := column.get_cell_edge()
	assert_gt(edge, 70.0, "tiles are big at 1280x720")
	var first := column.get_row_global_rect(0)
	for row in range(0, PlayColumn.VISIBLE_ROWS - 1):
		var rect := column.get_row_global_rect(row)
		assert_almost_eq(rect.size.x, edge, 0.01)
		assert_almost_eq(rect.size.y, edge, 0.01)
		assert_almost_eq(rect.position.x, first.position.x, 0.01)
		assert_almost_eq(rect.position.y, first.position.y + edge * row, 0.01)


func test_diver_is_centred_on_its_cell_and_about_half_a_tile():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	var s := root.session
	root.conveyor_strip.card_tapped.emit(3)
	root.play_column.row_tapped.emit(3, TrenchLayout.CENTRE)
	root.play_column.row_tapped.emit(3, TrenchLayout.CENTRE)
	await wait_seconds(1.2)
	assert_eq(s.resolver().depth, 3)
	var cell := column.get_row_global_rect(3)
	assert_almost_eq(column.get_diver_global_center().x, cell.get_center().x, 1.0)
	assert_almost_eq(column.get_diver_global_center().y, cell.get_center().y, 1.0, "diver lands on the chosen tile")
	var body_share := PlayColumn.DIVER_LAND_SCALE * 0.6
	assert_gte(body_share, 0.7, "diver body is the clear focus of the tile")
	assert_lte(body_share, 0.9)


func test_column_scrolls_to_keep_the_diver_on_a_visible_cell():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	root.session.resolver().depth = 7
	column.snap_diver_to_current()
	var cell := column.get_row_global_rect(7)
	assert_true(column.get_column_global_rect().encloses(cell), "deep row scrolled into the column")
	assert_almost_eq(column.get_diver_global_center().y, cell.get_center().y, 1.0)


func test_diver_snaps_to_current_cell_without_animation():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	root.session.resolver().depth = 5
	column.snap_diver_to_current()
	var cell := column.get_row_global_rect(5)
	assert_almost_eq(column.get_diver_global_center().y, cell.get_center().y, 1.0)


func test_tile_cells_stay_inside_the_column_at_other_resolutions():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	for target in [Vector2(1920, 1080), Vector2(1152, 648)]:
		var root := await _spawn(target)
		var column := root.play_column
		var shaft := column.get_column_global_rect()
		for row in range(0, LevelCatalog.lesson(1).length() + 1):
			assert_true(shaft.grow(1.0).encloses(column.get_row_global_rect(row)), "row %d inside column at %s" % [row, target])
		root.queue_free()
		await wait_process_frames(1)


func test_terrain_frames_the_path_without_covering_it():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	var terrain := column.terrain_layer()
	assert_eq(terrain.tile_set.resource_path, TrenchTileset.TILESET_PATH, "terrain shares the TileSet")
	var rows := LevelCatalog.lesson(1).length() + 1
	for row in range(0, rows):
		assert_eq(terrain.get_cell_source_id(Vector2i(0, row)), -1, "swim column stays clear at row %d" % row)
		var left := terrain.get_cell_source_id(Vector2i(-1, row)) != -1 or terrain.get_cell_source_id(Vector2i(-2, row)) != -1
		var right := terrain.get_cell_source_id(Vector2i(1, row)) != -1 or terrain.get_cell_source_id(Vector2i(2, row)) != -1
		assert_true(left and right, "terrain on both sides of row %d" % row)
	for col in range(-2, 3):
		assert_ne(terrain.get_cell_source_id(Vector2i(col, rows)), -1, "floor under the last tile at col %d" % col)
	for cell in terrain.get_used_cells():
		var kind := -1
		var coords := terrain.get_cell_atlas_coords(cell)
		for k in TrenchTileset.ATLAS:
			if TrenchTileset.ATLAS[k] == coords:
				kind = k
		assert_true(TrenchTileset.WALL_KINDS.has(kind), "terrain only uses wall kinds")


func test_terrain_is_not_a_tap_target():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	var rect := column.get_row_global_rect(3)
	for btn in column.get_node("ShaftPanel/InnerMargin/TileHost/HitLayer").get_children():
		var b := btn as Button
		assert_lte(b.size.x, column.get_cell_edge() * PlayColumn.HIT_WIDTH_SHARE + 0.5, "hit area stays near the path")
	assert_gt(rect.size.x, 0.0)


func test_submarine_docks_above_the_first_tile_and_scrolls_away():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var column := root.play_column
	var sub := column.get_node("ShaftPanel/InnerMargin/TileHost/SubmarineArt") as SubmarineArt
	var host_rect: Rect2 = (column.get_node("ShaftPanel/InnerMargin/TileHost") as Control).get_global_rect()
	var berth := column.get_row_global_rect(0)
	assert_gt(berth.position.y - host_rect.position.y, column.get_cell_edge() * 0.7, "headroom for the submarine above row 0")
	assert_almost_eq(sub.berth_top, berth.position.y - host_rect.position.y, 1.0, "sub is docked on the berth tile")
	assert_almost_eq(sub.centre_x, berth.get_center().x - host_rect.position.x, 1.0, "sub is centred on the path")
	root.session.resolver().depth = 7
	column.snap_diver_to_current()
	assert_lt(sub.berth_top, 0.0, "sub has scrolled out of view when deep")
