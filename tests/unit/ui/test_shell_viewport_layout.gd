extends GutTest

## The dive column, the convoy and every screen stay inside the viewport and centred.
## The window stretch is `expand`, so the logical viewport is 1280x720 at 1280x720 and
## 1280x722 at a 1024x577 window; the wider sizes check that nothing is pinned to 1280.

const SHELL_SCENE := "res://src/ui/screens/Shell.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1280, 722), Vector2i(1600, 720), Vector2i(1920, 1080)]
const TOLERANCE := 1.5

var _viewport: SubViewport
var _shell: Control


func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(_viewport)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate()
	_viewport.add_child(_shell)


func _resize(size: Vector2i) -> void:
	_viewport.size = size
	await wait_process_frames(3)


func _inside(rect: Rect2, bounds: Rect2) -> bool:
	return (
		rect.position.x >= bounds.position.x - TOLERANCE
		and rect.position.y >= bounds.position.y - TOLERANCE
		and rect.end.x <= bounds.end.x + TOLERANCE
		and rect.end.y <= bounds.end.y + TOLERANCE
	)


## True when an ancestor that clips its children hides the whole control (the dive
## column scrolls tiles past its window).
func _clipped_away(control: Control, root: Control) -> bool:
	var node := control.get_parent()
	while node != null and node != root:
		var clip := node as Control
		if clip != null and clip.clip_contents and not clip.get_global_rect().intersects(control.get_global_rect()):
			return true
		node = node.get_parent()
	return false


func test_req_ui_002_dive_column_and_convoy_inside_and_centred_at_every_size() -> void:
	for size in SIZES:
		await _resize(size)
		_shell.go_to(&"dive")
		await wait_process_frames(3)
		var bounds := Rect2(Vector2.ZERO, Vector2(size))
		var dive: Control = _shell.get_node("ScreenHost/DiveScreen")
		assert_eq(dive.get_global_rect(), bounds, "dive screen fills the viewport at %s" % size)
		for node_name in ["PlayColumn", "ConveyorStrip"]:
			var node: Control = dive.get_node(node_name)
			var rect := node.get_global_rect()
			assert_gt(rect.size.x, 0.0, "%s has a width at %s" % [node_name, size])
			assert_gt(rect.size.y, 0.0, "%s has a height at %s" % [node_name, size])
			assert_true(_inside(rect, bounds), "%s inside the viewport at %s: %s" % [node_name, size, rect])
			assert_almost_eq(rect.get_center().x, size.x * 0.5, TOLERANCE, "%s centred at %s" % [node_name, size])
		var column: Control = dive.get_node("PlayColumn")
		var convoy: Control = dive.get_node("ConveyorStrip")
		assert_almost_eq(column.get_global_rect().size.x, 640.0, TOLERANCE, "column keeps its width at %s" % size)
		assert_lt(column.get_global_rect().end.y, convoy.get_global_rect().position.y + TOLERANCE, "column sits above the convoy at %s" % size)
		assert_almost_eq(convoy.get_global_rect().end.y, size.y - 12.0, TOLERANCE, "convoy rests on the bottom margin at %s" % size)
		for gutter in ["LeftColumn", "RightColumn"]:
			var meters: Control = dive.get_node("SideMeters")
			var rect: Rect2 = meters.get_left_column_global_rect() if gutter == "LeftColumn" else meters.get_right_column_global_rect()
			assert_true(_inside(rect, bounds), "%s inside at %s" % [gutter, size])


func test_req_ui_001_every_screen_content_inside_the_viewport_at_every_size() -> void:
	for size in SIZES:
		await _resize(size)
		var bounds := Rect2(Vector2.ZERO, Vector2(size))
		for screen in RunFlow.SCREEN_IDS:
			_shell.close_modal()
			_shell.go_to(screen)
			if screen == &"pause" or screen == &"settings":
				_shell.open_modal(screen)
			await wait_process_frames(3)
			var host: Control = _shell.get_node("ModalHost" if screen == &"pause" or screen == &"settings" else "ScreenHost")
			var root: Control = host.get_child(host.get_child_count() - 1)
			for node in root.find_children("*", "Control", true, false):
				var control := node as Control
				if not control.is_visible_in_tree() or control.get_global_rect().size == Vector2.ZERO:
					continue
				if _clipped_away(control, root):
					continue
				assert_true(
					_inside(control.get_global_rect(), bounds),
					"%s/%s inside the viewport at %s: %s" % [screen, root.get_path_to(control), size, control.get_global_rect()]
				)


func test_req_ui_002_menu_screens_are_centred() -> void:
	for size in SIZES:
		await _resize(size)
		_shell.go_to(&"title")
		await wait_process_frames(3)
		var title: Control = _shell.get_node("ScreenHost/TitleScreen")
		for node_name in ["TitleLabel", "StatusLabel"]:
			var node: Control = title.get_node(node_name)
			assert_almost_eq(node.get_global_rect().get_center().x, size.x * 0.5, TOLERANCE, "title %s centred at %s" % [node_name, size])
		var menu_rect: Rect2 = title.get_node("Menu").get_global_rect()
		assert_lt(menu_rect.get_center().x, size.x * 0.5, "title menu sits left of the hero at %s" % size)
		assert_lt(absf(menu_rect.get_center().y - size.y * 0.5), size.y * 0.2, "title menu stays near the vertical centre at %s" % size)
		_shell.open_modal(&"pause")
		await wait_process_frames(3)
		var pause: Control = _shell.get_node("ModalHost").get_child(0)
		for node_name in ["ResumeButton", "SettingsButton", "QuitButton"]:
			assert_almost_eq(pause.get_node(node_name).get_global_rect().get_center().x, size.x * 0.5, TOLERANCE, "pause %s centred at %s" % [node_name, size])
		_shell.close_modal()


func test_req_art_001_backdrop_layers_do_not_stripe() -> void:
	for size in SIZES:
		await _resize(size)
		var backdrop: Control = _shell.get_node("Backdrop")
		var far: TextureRect = backdrop.get_node("FarLayer")
		var seabed: TextureRect = backdrop.get_node("SeabedLayer")
		assert_almost_eq(far.size.y, float(far.texture.get_height()), 0.01, "far layer is one texture tall at %s" % size)
		assert_almost_eq(seabed.size.y, float(seabed.texture.get_height()), 0.01, "seabed is one texture tall at %s" % size)
		assert_almost_eq(far.get_global_rect().position.y, 0.0, 0.01, "far layer pinned to the top at %s" % size)
		assert_almost_eq(seabed.get_global_rect().end.y, float(size.y), 0.01, "seabed pinned to the bottom at %s" % size)
		assert_false(backdrop.get_node("WaterLayer").visible, "an empty layer stays hidden")
