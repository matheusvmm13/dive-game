extends GutTest

const PROGRESS_PATH := "user://test_shell_progress.cfg"


func after_all() -> void:
	DirAccess.remove_absolute(PROGRESS_PATH)


func _shell(window: Vector2) -> StageShell:
	DirAccess.remove_absolute(PROGRESS_PATH)
	var shell := StageShell.new()
	shell.progress_path = PROGRESS_PATH
	shell.launch_options = LaunchOptions.from_args(PackedStringArray(["--no-tutorial"]))
	add_child_autofree(shell)
	await wait_process_frames(2)
	shell.main.session.brief.enabled = false
	shell.main.session.brief.dismiss()
	shell.relayout(window)
	await wait_process_frames(2)
	return shell


func test_the_stage_frame_is_the_deep_sea_colour():
	assert_eq(StageShell.FRAME, Color("#060b14"))


func test_the_game_lives_in_a_270_by_480_nearest_filtered_viewport():
	var shell := await _shell(Vector2(1080, 1920))
	assert_eq(shell.viewport.size, Vector2i(270, 480))
	assert_eq(shell.viewport.canvas_item_default_texture_filter, Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	assert_eq(shell.container.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_false(shell.container.stretch)


func test_main_runs_inside_the_viewport_with_a_session():
	var shell := await _shell(Vector2(1080, 1920))
	assert_eq(shell.main.get_viewport(), shell.viewport)
	assert_not_null(shell.main.session)
	assert_true(shell.main.game.visible)


func test_a_phone_window_is_filled_edge_to_edge_at_an_integer_scale():
	var shell := await _shell(Vector2(1080, 1920))
	assert_eq(shell.container.scale, Vector2(4, 4))
	assert_eq(shell.container.position, Vector2.ZERO)
	assert_false(shell.left.visible)
	assert_false(shell.right.visible)


func test_a_desktop_window_centres_the_playfield_and_shows_both_companions():
	var shell := await _shell(Vector2(1920, 1080))
	assert_eq(shell.container.scale, Vector2(2, 2))
	assert_eq(shell.container.position, Vector2(690, 60))
	assert_true(shell.left.visible)
	assert_true(shell.right.visible)
	assert_almost_eq(shell.left.position.x + shell.left.size.x * shell.left.scale.x, 690.0, 0.5)
	assert_almost_eq(shell.right.position.x, 1230.0, 0.5)


func test_resizing_back_to_a_phone_hides_the_companions_again():
	var shell := await _shell(Vector2(1920, 1080))
	shell.relayout(Vector2(540, 960))
	assert_false(shell.left.visible)
	assert_false(shell.right.visible)


func test_screen_pixels_map_back_to_canvas_pixels_for_taps():
	var shell := await _shell(Vector2(1920, 1080))
	var to_canvas := shell.container.get_global_transform_with_canvas().affine_inverse()
	assert_eq(to_canvas * Vector2(690, 60), Vector2.ZERO)
	assert_eq(to_canvas * Vector2(1230, 1020), Vector2(270, 480))
	assert_eq(to_canvas * Vector2(960, 540), Vector2(135, 240))


func test_there_are_no_scrollbars_anywhere_in_the_shell():
	var shell := await _shell(Vector2(360, 640))
	assert_eq(_count(shell, ScrollContainer) + _count(shell, ScrollBar), 0)


func test_the_playfield_never_leaves_the_window_on_narrow_phones():
	var shell := await _shell(Vector2(360, 640))
	var size := Vector2(270, 480) * shell.container.scale
	assert_true(Rect2(Vector2.ZERO, Vector2(360, 640)).encloses(Rect2(shell.container.position, size)))


func _click(shell: StageShell, screen_pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = screen_pos
	event.global_position = screen_pos
	event.pressed = true
	get_viewport().push_input(event)
	await wait_process_frames(2)


func test_a_click_on_the_scaled_playfield_taps_the_conveyor_inside_the_viewport():
	var shell := await _shell(Vector2(1080, 1920))
	var slot := UiMetrics.slot_rect(5)
	await _click(shell, slot.get_center() * 4.0)
	assert_eq(shell.main.session.planner.slot, 5)


func test_a_click_on_a_centred_desktop_playfield_lands_on_the_right_canvas_pixel():
	var shell := await _shell(Vector2(1920, 1080))
	var slot := UiMetrics.slot_rect(4)
	await _click(shell, shell.container.position + slot.get_center() * 2.0)
	assert_eq(shell.main.session.planner.slot, 4)


func test_a_number_key_reaches_the_game_through_the_shell():
	var shell := await _shell(Vector2(1080, 1920))
	var key := InputEventKey.new()
	key.keycode = KEY_3
	key.pressed = true
	shell.viewport.push_input(key)
	await wait_process_frames(2)
	assert_eq(shell.main.session.planner.slot, 3)


func _count(node: Node, type: Variant) -> int:
	var total := 1 if is_instance_of(node, type) else 0
	for child in node.get_children():
		total += _count(child, type)
	return total


# --- companions ----------------------------------------------------------------------

func test_companions_are_invisible_below_the_wide_threshold_and_visible_above_it():
	var shell := await _shell(Vector2(1080, 1920))
	assert_false(shell.left.visible)
	assert_false(shell.right.visible)
	shell.relayout(Vector2(1080 + 2 * StageLayout.PANEL_MIN, 1920))
	assert_true(shell.left.visible)
	assert_true(shell.right.visible)


func test_the_companions_draw_every_state_without_errors():
	var shell := await _shell(Vector2(1920, 1080))
	var loot: Array[Treasure] = []
	for dots in range(1, 6):
		var treasure := Treasure.of_dots(dots, Treasure.POINT_RANGES[dots].x)
		treasure.known = dots % 2 == 0
		loot.append(treasure)
	shell.main.session.resolver().set_carried(loot)
	for window in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(2560, 1440), Vector2(3440, 1440)]:
		shell.relayout(window)
		await wait_process_frames(2)
		assert_true(shell.left.visible)
		assert_gt(shell.left.size.x, 90.0, "room for the ledger at %s" % window)
	shell.main.session.screen = GameSession.SCREEN_INTERMISSION
	await wait_process_frames(2)
	assert_eq(shell.left.session, shell.main.session)
	assert_eq(shell.right.session, shell.main.session)


func test_the_left_panel_reads_the_same_gold_as_the_hud():
	var shell := await _shell(Vector2(1920, 1080))
	var session: GameSession = shell.main.session
	session.run.state.research_points = 7
	var panel := LedgerPanelModel.from(session)
	assert_eq(panel.ledger.banked, HudModel.from(session).research_points)
	assert_eq(panel.ledger.label, LedgerModel.for_dive(session).label)
