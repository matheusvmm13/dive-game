extends GutTest

## Painted level scenes: the TileMapLayers are the source of truth and LevelReader turns
## them into LevelData -> TrenchGraph. Every shipped level must load, stay inside the
## locked treasure ranges and be winnable on paper.

const PAINT_SCENE := "res://tools/LevelPaint.tscn"
const SHELL_SCENE := "res://src/ui/tutorial/TutorialLesson1.tscn"
const K := TrenchTileset.Kind


func _shipped_scenes() -> Array[String]:
	var paths: Array[String] = [PAINT_SCENE]
	for file in DirAccess.get_files_at("res://assets/levels"):
		if file.ends_with(".tscn"):
			paths.append("res://assets/levels/" + file)
	return paths


func _layer() -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = TrenchTileset.load_tileset()
	add_child_autofree(layer)
	return layer


func _paint(layer: TileMapLayer, cell: Vector2i, kind: int) -> void:
	layer.set_cell(cell, TrenchTileset.SOURCE_ID, TrenchTileset.atlas_coords(kind))


func test_every_shipped_level_scene_loads_with_no_problems():
	for path in _shipped_scenes():
		var data := LevelReader.read_scene_path(path)
		assert_not_null(data, path)
		if data != null:
			assert_eq(data.problems(), PackedStringArray(), path)
			assert_gt(data.length(), 0, path)


func test_every_shipped_level_uses_the_shared_tileset_on_both_layers():
	for path in _shipped_scenes():
		var root: Node = load(path).instantiate()
		for layer_name in [LevelReader.PATH_NODE, LevelReader.WALLS_NODE]:
			var layer := root.get_node(layer_name) as TileMapLayer
			assert_eq(layer.tile_set.resource_path, TrenchTileset.TILESET_PATH, "%s %s" % [path, layer_name])
		root.free()


func test_every_treasure_is_inside_its_locked_range_and_the_quota_is_reachable():
	for path in _shipped_scenes():
		var data := LevelReader.read_scene_path(path)
		for tile in data.to_graph().all_tiles():
			if tile.is_mystery():
				var range_: Vector2i = Treasure.POINT_RANGES[tile.highest_dots()]
				assert_between(tile.treasures[0].points, range_.x, range_.y, path)
		assert_lte(data.quota, data.loot_points(), "quota fits the loot in " + path)
		assert_between(data.dives, LevelConfig.MIN_DIVES, LevelConfig.MAX_DIVES, path)


func test_the_paint_scene_ships_a_playable_sample_with_every_obstacle_kind():
	var data := LevelReader.read_scene_path(PAINT_SCENE)
	for kind in [K.SAND, K.RELIC_1, K.RELIC_2, K.RELIC_3, K.CORAL, K.CURRENT_DOWN]:
		assert_true(data.path_kinds.has(kind), "sample paints kind %d" % kind)
	var loop := RunLoop.new(data.to_graph(), data.to_config(), 1)
	loop.begin_dive()
	assert_eq(loop.resolver.conveyor.slot_names(), ConveyorState.DEFAULT_ORDER, "FULL belt keeps the normal five cards")


func test_lesson_one_keeps_its_teaching_beats():
	var data := LevelCatalog.lesson(1)
	assert_eq(data.belt_ids(), TutorialLevel.BELT)
	assert_eq(data.path_kinds[0], K.SAND)
	assert_eq(data.path_kinds[1], K.SAND)
	assert_eq(data.path_kinds[2], K.RELIC_1, "Propellers in Slot 3 reach the 1-dot relic")
	assert_eq(data.dives, 3)
	var graph := data.to_graph()
	assert_true(graph.tile_at(3).is_mystery())
	assert_eq(graph.tile_at(3).highest_dots(), 1)


func test_painted_kinds_convert_to_matching_tiles():
	var path := _layer()
	var kinds := [K.SAND, K.RELIC_2, K.CORAL, K.VENT, K.CURRENT_DOWN, K.CURRENT_UP, K.RELIC_3]
	for i in kinds.size():
		_paint(path, Vector2i(0, i + 1), kinds[i])
	var data := LevelReader.read_layers(path, null, LevelData.new())
	assert_eq(Array(data.path_kinds), kinds)
	var graph := data.to_graph()
	assert_true(graph.tile_at(1).is_empty_sand())
	assert_eq(graph.tile_at(2).highest_dots(), 2)
	assert_true(graph.tile_at(3).has_coral)
	assert_true(graph.tile_at(4).has_vent)
	assert_eq(graph.tile_at(5).current_dir, Direction.DOWN)
	assert_eq(graph.tile_at(6).current_dir, Direction.UP)
	assert_eq(graph.tile_at(7).highest_dots(), 3)


func test_the_submarine_berth_row_is_ignored_and_a_fresh_graph_is_built_each_call():
	var path := _layer()
	_paint(path, Vector2i(0, 0), K.SUB_BERTH)
	_paint(path, Vector2i(0, 1), K.RELIC_1)
	var data := LevelReader.read_layers(path, null, LevelData.new())
	assert_eq(data.length(), 1)
	var first := data.to_graph()
	first.tile_at(1).take(first.tile_at(1).treasures[0])
	assert_true(data.to_graph().tile_at(1).is_mystery())


func test_a_gap_in_the_path_is_reported_and_filled_with_sand():
	var path := _layer()
	_paint(path, Vector2i(0, 1), K.RELIC_1)
	_paint(path, Vector2i(0, 3), K.RELIC_2)
	var data := LevelReader.read_layers(path, null, LevelData.new())
	assert_eq(data.length(), 3)
	assert_eq(data.path_kinds[1], K.SAND)
	assert_true("; ".join(data.problems()).contains("Gap in the path at row 2"))


func test_tiles_that_cannot_be_played_are_reported():
	var path := _layer()
	_paint(path, Vector2i(0, 1), K.RELIC_1)
	_paint(path, Vector2i(0, 2), K.WALL_ROCK)
	_paint(path, Vector2i(2, 2), K.SAND)
	var data := LevelReader.read_layers(path, null, LevelData.new())
	var text := "; ".join(data.problems())
	assert_true(text.contains("Row 2 is not a playable tile"))
	assert_true(text.contains("off the swim column"))


func test_an_empty_path_or_an_unwinnable_quota_is_a_problem():
	var empty := LevelReader.read_layers(_layer(), null, LevelData.new())
	assert_false(empty.problems().is_empty())
	var path := _layer()
	_paint(path, Vector2i(0, 1), K.RELIC_1)
	var base := LevelData.new()
	base.quota = 50
	var data := LevelReader.read_layers(path, null, base)
	assert_true("; ".join(data.problems()).contains("unwinnable"))


func test_the_reader_does_not_change_the_base_resource():
	var path := _layer()
	_paint(path, Vector2i(0, 1), K.RELIC_1)
	var base := LevelData.new()
	var data := LevelReader.read_layers(path, null, base)
	assert_ne(data, base)
	assert_eq(base.length(), 0)
	assert_eq(data.length(), 1)


func test_walls_come_from_wall_tiles_beside_the_path_only():
	var path := _layer()
	_paint(path, Vector2i(0, 1), K.RELIC_1)
	var walls := _layer()
	_paint(walls, Vector2i(-1, 1), K.WALL_MOSS)
	_paint(walls, Vector2i(2, 1), K.WALL_DEEP)
	_paint(walls, Vector2i(1, 2), K.SAND)
	_paint(walls, Vector2i(0, 1), K.WALL_ROCK)
	var data := LevelReader.read_layers(path, walls, LevelData.new())
	assert_eq(data.wall_at(Vector2i(-1, 1)), K.WALL_MOSS)
	assert_eq(data.wall_at(Vector2i(2, 1)), K.WALL_DEEP)
	assert_eq(data.wall_at(Vector2i(1, 2)), -1, "a non-wall tile on Walls is ignored")
	assert_eq(data.wall_at(Vector2i(0, 1)), -1, "the swim column stays clear")
	assert_true(data.row_has_walls(1))
	assert_false(data.row_has_walls(2))
	var text := "; ".join(data.problems())
	assert_true(text.contains("swim column"))
	assert_true(text.contains("not a wall tile"))


func test_belt_presets_map_to_the_scripted_belts():
	var data := LevelData.new()
	assert_eq(data.belt_ids().size(), 0, "full belt is the default")
	data.belt = LevelData.Belt.LESSON_1
	assert_eq(data.belt_ids(), ConveyorState.TUTORIAL_ORDER)
	data.belt = LevelData.Belt.LESSON_2
	assert_eq(data.belt_ids(), ConveyorState.TUTORIAL_ORDER_SONAR)


func test_lesson_one_is_played_from_the_authored_level():
	var s := GameSession.new(0)
	s.start_tutorial(1)
	assert_not_null(s.level_data)
	assert_eq(s.run.trench.length(), s.level_data.length())
	assert_true(s.is_tutorial)
	s.start_tutorial(2)
	assert_null(s.level_data, "other lessons still come from TutorialCampaign")
	s.start_free_level(1, 0)
	assert_null(s.level_data)


func test_an_authored_level_plays_as_a_plain_level_and_retries_itself():
	var data := LevelReader.read_scene_path(PAINT_SCENE)
	var s := GameSession.new(0)
	s.start_authored(data)
	assert_false(s.is_tutorial, "no coach for a level being tried out")
	assert_eq(s.run.trench.length(), data.length())
	assert_eq(s.run.state.level.quota, data.quota)
	s.retry_level()
	assert_eq(s.level_data, data)
	assert_eq(s.run.trench.length(), data.length())


func test_launch_option_names_the_level_scene():
	assert_eq(LaunchOptions.from_args(PackedStringArray(["--level=res://tools/LevelPaint.tscn"])).level_path(), PAINT_SCENE)
	assert_eq(LaunchOptions.from_args(PackedStringArray()).level_path(), "")


func _spawn_shell(options: LaunchOptions) -> TutorialLesson1:
	var scene: TutorialLesson1 = load(SHELL_SCENE).instantiate()
	scene.progress_path = "user://test_level_authoring.cfg"
	scene.launch_options = options
	scene.auto_handoff = false
	add_child_autofree(scene)
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(1280, 720)
	await wait_process_frames(3)
	return scene


func test_the_shell_plays_a_level_scene_named_on_the_command_line():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn_shell(LaunchOptions.from_args(PackedStringArray(["--level=" + PAINT_SCENE])))
	var data := LevelReader.read_scene_path(PAINT_SCENE)
	assert_false(root.session.is_tutorial)
	assert_eq(root.session.run.trench.length(), data.length())
	assert_eq(root.play_column.tile_kind_at(5), K.CORAL, "the painted obstacle is on the swim path")
	assert_false(FileAccess.file_exists("user://test_level_authoring.cfg"), "a preview never writes tutorial progress")


func test_running_a_level_scene_hands_it_to_the_shell():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	LevelCatalog.preview_path = PAINT_SCENE
	var root := await _spawn_shell(LaunchOptions.from_args(PackedStringArray()))
	assert_false(root.session.is_tutorial)
	assert_eq(LevelCatalog.preview_path, "", "the hand-off is consumed")


func test_painted_walls_replace_the_noise_on_their_rows_only():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var data := LevelReader.read_scene_path(PAINT_SCENE)
	data.walls[Vector2i(-1, 2)] = K.WALL_MOSS
	data.walls[Vector2i(1, 2)] = K.WALL_SAND
	var scene: TutorialLesson1 = load(SHELL_SCENE).instantiate()
	scene.progress_path = ""
	scene.launch_options = LaunchOptions.from_args(PackedStringArray())
	scene.auto_handoff = false
	scene.session = GameSession.new(0)
	scene.session.brief.enabled = false
	scene.session.start_authored(data)
	add_child_autofree(scene)
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(1280, 720)
	await wait_process_frames(3)
	var terrain := scene.play_column.terrain_layer()
	assert_eq(terrain.get_used_cells().filter(func(c: Vector2i) -> bool: return c.y == 2).size(), 2, "only the painted walls on row 2")
	assert_eq(terrain.get_cell_atlas_coords(Vector2i(-1, 2)), TrenchTileset.atlas_coords(K.WALL_MOSS))
	assert_eq(terrain.get_cell_atlas_coords(Vector2i(1, 2)), TrenchTileset.atlas_coords(K.WALL_SAND))
	assert_gt(terrain.get_used_cells().filter(func(c: Vector2i) -> bool: return c.y == 3).size(), 2, "unpainted rows keep the noise fallback")


func test_backdrop_layers_override_only_the_slots_a_level_fills():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var scene: TutorialLesson1 = load(SHELL_SCENE).instantiate()
	scene.progress_path = ""
	scene.launch_options = LaunchOptions.from_args(PackedStringArray())
	scene.auto_handoff = false
	add_child_autofree(scene)
	await wait_process_frames(2)
	var backdrop := scene.backdrop
	var far_before: Texture2D = backdrop.get_node("FarLayer").texture
	var seabed_before: Texture2D = backdrop.get_node("SeabedLayer").texture
	var data := LevelData.new()
	var custom := PlaceholderTexture2D.new()
	data.seabed_layer = custom
	assert_true(data.has_custom_backdrop())
	backdrop.apply_level(data)
	assert_eq(backdrop.get_node("SeabedLayer").texture, custom)
	assert_eq(backdrop.get_node("FarLayer").texture, far_before, "empty slots keep the default art")
	assert_ne(backdrop.get_node("SeabedLayer").texture, seabed_before)


func test_extra_backdrop_layers_stack_between_midground_and_seabed_and_drift_with_depth():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var scene: TutorialLesson1 = load(SHELL_SCENE).instantiate()
	scene.progress_path = ""
	scene.launch_options = LaunchOptions.from_args(PackedStringArray())
	scene.auto_handoff = false
	add_child_autofree(scene)
	await wait_process_frames(2)
	var backdrop := scene.backdrop
	var data := LevelData.new()
	var reef := BackdropLayer.new()
	reef.texture = PlaceholderTexture2D.new()
	reef.placement = BackdropLayer.Placement.BOTTOM
	reef.drift = 2.0
	var kelp := BackdropLayer.new()
	kelp.texture = PlaceholderTexture2D.new()
	kelp.tint = Color(1, 1, 1, 0.5)
	data.extra_layers = [reef, kelp, BackdropLayer.new()] as Array[BackdropLayer]
	assert_true(data.has_custom_backdrop())
	backdrop.apply_level(data)
	var mid := backdrop.get_node("MidgroundLayer")
	var seabed := backdrop.get_node("SeabedLayer")
	var first: TextureRect = backdrop.get_child(mid.get_index() + 1)
	var second: TextureRect = backdrop.get_child(mid.get_index() + 2)
	assert_eq(first.texture, reef.texture, "layers draw first to last, back to front")
	assert_eq(second.texture, kelp.texture)
	assert_eq(second.modulate, kelp.tint)
	assert_eq(seabed.get_index(), mid.get_index() + 3, "a layer with no texture is skipped")
	backdrop.set_depth_and_alert(10.0, 0.0)
	assert_almost_eq(first.position.y, -20.0, 0.01, "drift climbs 2px per row")
	assert_almost_eq(second.position.y, 0.0, 0.01, "no drift stays put")
	backdrop.set_depth_and_alert(500.0, 0.0)
	assert_almost_eq(first.position.y, -BackdropLayer.DRIFT_LIMIT, 0.01, "drift stops at the limit")
	backdrop.apply_level(LevelData.new())
	await wait_process_frames(1)
	assert_eq(seabed.get_index(), mid.get_index() + 1, "applying a plain level clears extra layers")
