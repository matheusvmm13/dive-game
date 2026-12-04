extends GutTest

## Every tile a selected card can reach is on screen, with the diver, however deep the
## diver is; fork lanes are drawn and can be picked.

const SHELL_SCENE := "res://src/ui/screens/Shell.tscn"
const SEED := 5
const FORK_ROW := 5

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


func _session() -> GameSession:
	return Run._session


func _dive_to(depth: int) -> void:
	Run.cancel_pressed()
	_session().resolver().depth = depth
	_column.snap_diver_to_current()
	_column.refresh()


func _visible(rect: Rect2) -> bool:
	return _column.get_column_global_rect().grow(1.0).encloses(rect)


func _assert_reach_on_screen(label: String) -> void:
	var planner := _session().planner
	var destinations := planner.destinations()
	assert_false(destinations.is_empty(), "%s has targets" % label)
	for d in destinations:
		assert_true(_visible(_column.get_row_global_rect(d.row, d.column)), "%s: tile %d (row %d) on screen" % [label, d.depth, d.row])
	assert_true(_visible(Rect2(_column.get_diver_global_center() - Vector2.ONE, Vector2.ONE * 2.0)), "%s: diver on screen" % label)


func test_every_reachable_tile_and_the_diver_are_visible_at_any_depth() -> void:
	for depth in range(0, 10):
		for slot in [2, 3, 4, 5]:
			var card := _session().resolver().conveyor.slots[slot - 1]
			if card != ConveyorState.ID_PROPELLERS and card != ConveyorState.ID_TOW:
				continue
			_dive_to(depth)
			Run.card_selected(slot - 1)
			await wait_process_frames(2)
			if _session().planner.destinations().is_empty():
				continue
			_assert_reach_on_screen("depth %d slot %d" % [depth, slot])


func test_window_zooms_out_in_integer_steps_for_a_long_reach_and_returns_to_normal() -> void:
	_dive_to(7)
	Run.card_selected(4)
	await wait_process_frames(2)
	assert_lt(_column.zoom(), 1.0, "zoomed out to fit the reach")
	assert_true(PlayColumn.ZOOM_STEPS.has(_column.zoom()), "only the integer-ratio steps 1, 0.5 and 0.25")
	assert_gte(_column.get_cell_edge(), 16.0 - 0.01, "tiles keep a readable size")
	Run.cancel_pressed()
	await wait_process_frames(2)
	assert_eq(_column.zoom(), 1.0, "back to 1:1 once nothing is highlighted")


func test_fork_lanes_are_drawn_and_the_lane_can_be_picked() -> void:
	var lanes := {}
	for cell in TrenchLayout.cells(_session().resolver()):
		if cell.column != TrenchLayout.CENTRE:
			lanes[Vector2i(cell.row, cell.column)] = true
	assert_true(lanes.has(Vector2i(FORK_ROW, TrenchLayout.LEFT)), "seed %d has a fork at row %d" % [SEED, FORK_ROW])
	for key in lanes:
		assert_not_null(_column.tile_node(key.x, key.y), "lane tile at row %d column %d is drawn" % [key.x, key.y])
	_dive_to(3)
	Run.card_selected(4)
	await wait_process_frames(2)
	var picked := false
	for d in _session().planner.destinations():
		if d.row == FORK_ROW and d.column == TrenchLayout.RIGHT:
			picked = true
			assert_true(_visible(_column.get_row_global_rect(d.row, d.column)), "right lane target is on screen")
			assert_ne(_column.get_row_global_rect(d.row, d.column).position.x, _column.get_row_global_rect(d.row, TrenchLayout.LEFT).position.x, "the lanes sit side by side")
	assert_true(picked, "the right lane is a legal target from above the fork")
