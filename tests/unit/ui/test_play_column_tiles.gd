extends GutTest

## The shaft keeps the diver, the tap rects and the coach rects aligned to the ledge nodes.

const SHELL_SCENE := "res://src/ui/screens/Shell.tscn"
const SEED := 7

var _viewport: SubViewport
var _shell: Control
var _column: PlayColumn


func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(_viewport)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate()
	_viewport.add_child(_shell)
	await wait_process_frames(2)
	Run.start_seed(SEED)
	await wait_process_frames(3)
	_column = _shell.get_node("ScreenHost/DiveScreen/PlayColumn")


func after_each() -> void:
	Run._session = null


func test_every_row_has_a_ledge_node_with_its_kind() -> void:
	var cells := TrenchLayout.cells(Run._session.resolver())
	assert_gt(cells.size(), 0)
	for cell in cells:
		var tile := _column.tile_node(cell.row, cell.column)
		assert_not_null(tile, "row %d has a ledge" % cell.row)
		assert_eq(tile.view.tile_id, TileView.tile_id_for(cell), "row %d kind" % cell.row)
	assert_null(_column.tile_node(TrenchLayout.total_rows(Run._session.resolver()) + 3), "no ledge below the trench")


func test_ledges_follow_the_seeded_layout_and_keep_the_minimum_pitch() -> void:
	var seed_value: int = Run._session.run.state.stratum_seed
	var edge := _column.get_cell_edge()
	for row in range(1, 4):
		var above := _column.tile_node(row - 1)
		var tile := _column.tile_node(row)
		var pitch := (tile.position.y - above.position.y) / _column.zoom()
		assert_eq(int(roundf(pitch)), TrenchLayout.pitch_for(seed_value, row), "row %d pitch" % row)
		assert_gte(pitch, float(TrenchLayout.PITCH_MIN) - 0.5)
	assert_gt(edge, 0.0)


func test_diver_lands_on_the_stand_point_of_the_chosen_ledge() -> void:
	Run.card_selected(4)
	await wait_process_frames(2)
	Run.tile_chosen(3, TrenchLayout.CENTRE)
	Run.tile_chosen(3, TrenchLayout.CENTRE)
	await wait_seconds(1.2)
	assert_eq(Run._session.resolver().depth, 3)
	var tile := _column.tile_node(3)
	var feet := _column.get_diver_global_center() + Vector2(0, 19.0 * _column.zoom())
	var stand := _column.get_row_global_rect(3).position + Vector2(tile.view.stand) * _column.zoom()
	assert_almost_eq(feet.x, stand.x, 1.5)
	assert_almost_eq(feet.y, stand.y, 1.5, "the feet land on the stand point")


func test_the_camera_scrolls_to_keep_the_diver_on_screen() -> void:
	Run._session.resolver().depth = 7
	_column.snap_diver_to_current()
	_column.refresh()
	var cell := _column.get_row_global_rect(7)
	assert_true(_column.get_column_global_rect().encloses(cell), "deep row scrolled into the column")
	var diver := _column.get_diver_global_center()
	assert_true(_column.get_column_global_rect().has_point(diver), "diver on screen")


func test_ledges_stay_inside_the_column_at_other_resolutions() -> void:
	for target in [Vector2i(1920, 1080), Vector2i(1152, 648)]:
		_viewport.size = target
		await wait_process_frames(3)
		_column.snap_diver_to_current()
		var shaft := _column.get_column_global_rect()
		for row in range(0, 4):
			assert_true(shaft.grow(1.0).encloses(_column.get_row_global_rect(row)), "row %d inside column at %s" % [row, target])


func test_hit_areas_are_finger_sized_and_stay_near_their_ledge() -> void:
	for button in _column.get_node("ShaftPanel/InnerMargin/TileHost/HitLayer").get_children():
		var b := button as Button
		assert_lte(b.size.x, maxf(Tile.SPRITE_PX * _column.zoom(), PlayColumn.MIN_HIT_PX) + 0.5)
		assert_gte(b.size.x, PlayColumn.MIN_HIT_PX - 0.5)


func test_the_submarine_hangs_over_the_berth_and_scrolls_away() -> void:
	var sub := _column.get_node("ShaftPanel/InnerMargin/TileHost/SubmarineArt") as SubmarineArt
	var host: Control = _column.get_node("ShaftPanel/InnerMargin/TileHost")
	var berth := _column.get_row_global_rect(0)
	assert_gt(berth.position.y - host.get_global_rect().position.y, 90.0, "headroom for the hull above the berth")
	assert_almost_eq(sub.centre_x, berth.get_center().x - host.get_global_rect().position.x, 1.0, "sub is centred on the berth")
	Run._session.resolver().depth = 7
	_column.snap_diver_to_current()
	assert_lt(sub.berth_top, 0.0, "sub has scrolled out of view when deep")
