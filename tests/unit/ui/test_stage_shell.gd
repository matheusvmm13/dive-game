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


func test_the_stage_backdrop_is_the_darkest_pack_blue():
	assert_eq(StageShell.BACKDROP, PackPalette.ABYSS)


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


func test_a_desktop_window_centres_the_column_on_a_full_window_backdrop():
	var shell := await _shell(Vector2(1920, 1080))
	assert_eq(shell.container.scale, Vector2(2, 2))
	assert_eq(shell.container.position, Vector2(690, 60))
	assert_eq(shell.layout.backdrop, Rect2(0, 0, 1920, 1080))


func test_resizing_to_a_phone_refills_the_window_with_the_column():
	var shell := await _shell(Vector2(1920, 1080))
	shell.relayout(Vector2(540, 960))
	assert_eq(shell.container.position, Vector2.ZERO)
	assert_eq(shell.container.scale, Vector2(2, 2))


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


# --- no companions, a painted backdrop -----------------------------------------------

func test_the_shell_has_no_companion_panels():
	var shell := await _shell(Vector2(1920, 1080))
	assert_false("left" in shell)
	assert_false("right" in shell)
	assert_eq(shell.get_child_count(), 1, "only the viewport container")


func test_the_backdrop_draws_at_every_window_size_without_errors():
	var shell := await _shell(Vector2(1920, 1080))
	for window in [Vector2(1920, 1080), Vector2(540, 960), Vector2(1000, 1000), Vector2(3440, 1440)]:
		shell.relayout(window)
		await wait_process_frames(2)
	assert_not_null(shell.layout)


func test_the_shell_filters_nearest_everywhere():
	var shell := await _shell(Vector2(1920, 1080))
	assert_eq(shell.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
