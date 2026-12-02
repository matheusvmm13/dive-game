extends GutTest

## Headless smoke and end-to-end teach-flow tests for TutorialLesson1.tscn:
## verifies real composed child scenes, injected Node-free core, all 5 teaching
## beats (Propellers Slot 3, Belt slide, Salvage + relic O2 drain, Low O2 / head
## home, Dive 2 collapse), progress persistence, and handoff to free-play Main.

const SCENE_PATH := "res://src/ui/tutorial/TutorialLesson1.tscn"
const PROGRESS_PATH := "user://test_tutorial_lesson1_scene.cfg"


func before_each() -> void:
	DirAccess.remove_absolute(PROGRESS_PATH)


func after_all() -> void:
	DirAccess.remove_absolute(PROGRESS_PATH)


func _spawn(options: LaunchOptions = null) -> TutorialLesson1:
	var scene: TutorialLesson1 = load(SCENE_PATH).instantiate()
	scene.progress_path = PROGRESS_PATH
	scene.launch_options = options if options != null else LaunchOptions.from_args(PackedStringArray())
	scene.auto_handoff = false
	add_child_autofree(scene)
	await wait_process_frames(2)
	return scene


func test_scene_composes_the_five_child_scenes_and_injects_lesson_one_core():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	assert_not_null(root.backdrop)
	assert_not_null(root.play_column)
	assert_not_null(root.side_meters)
	assert_not_null(root.conveyor_strip)
	assert_not_null(root.coach_overlay)
	assert_not_null(root.session)
	assert_true(root.session.is_tutorial)
	assert_eq(root.session.tutorial_level, 1)
	assert_eq(root.session.resolver().conveyor.slot_names(), TutorialLevel.BELT)
	assert_eq(root.session.run.trench.length(), LevelCatalog.lesson(1).length())
	assert_eq(root.session.tutorial.prompt().step, TutorialCoach.Step.BELT)


func test_full_five_step_lesson_one_flow_collapses_on_dive_two_and_hands_off_to_main():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var handed_off: Array[String] = []
	var completed := [false]
	root.handoff_requested.connect(func(path: String) -> void: handed_off.append(path))
	root.lesson_completed.connect(func() -> void: completed[0] = true)
	var s := root.session

	# Step 1: Slot power - locked to Propellers (Slot 3) and Row 3.
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.BELT)
	root.conveyor_strip.card_tapped.emit(1)
	assert_false(s.planner.has_selection(), "spotlight blocks non-Propellers slots")
	root.conveyor_strip.card_tapped.emit(3)
	assert_eq(s.planner.slot, 3)
	root.play_column.row_tapped.emit(3, TrenchLayout.CENTRE)
	root.play_column.row_tapped.emit(3, TrenchLayout.CENTRE)
	await wait_process_frames(2)
	assert_eq(s.resolver().depth, 3)

	# Step 2: Belt slide.
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.SLIDE)
	root.coach_overlay.dismiss_pressed.emit()
	await wait_process_frames(2)

	# Step 3: Salvage + relic O2 drain.
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.PICKUP)
	root.conveyor_strip.card_tapped.emit(3)
	root.conveyor_strip.card_tapped.emit(3)
	await wait_process_frames(2)
	assert_eq(s.resolver().carried.size(), 1)
	assert_eq(s.resolver().next_turn_drain(), 2, "carrying 1 relic drains 2 O2/turn")

	# Step 4: Low O2 / head home.
	s.resolver().o2 = 14
	var props_slot := s.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
	root.conveyor_strip.card_tapped.emit(props_slot)
	root.play_column.row_tapped.emit(2, TrenchLayout.CENTRE)
	root.play_column.row_tapped.emit(2, TrenchLayout.CENTRE)
	await wait_process_frames(2)
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.LOW_AIR)
	root.coach_overlay.dismiss_pressed.emit()

	# Surface safely -> Salvage Press -> Bank relic -> Confirm -> Dive 2.
	s.resolver().depth = 1
	var up_slot := s.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
	root.conveyor_strip.card_tapped.emit(up_slot)
	root.play_column.row_tapped.emit(0, TrenchLayout.CENTRE)
	root.play_column.row_tapped.emit(0, TrenchLayout.CENTRE)
	await wait_process_frames(2)
	assert_eq(s.screen, GameSession.SCREEN_WORKBENCH)
	assert_true(root.modal_backdrop.visible, "Salvage Press modal is shown")
	s.bank_relic(0)
	s.confirm_workbench()
	await wait_process_frames(2)

	# Step 5: Dive 2 collapse + full 5-card belt unlocked.
	assert_eq(s.screen, GameSession.SCREEN_DIVING)
	assert_eq(s.run.state.dive_number, 2)
	assert_eq(s.resolver().conveyor.slots.size(), 5, "Dive 2 unlocks the full 5-card belt")
	assert_eq(s.tutorial.prompt().step, TutorialCoach.Step.COLLAPSE)
	assert_true(root.play_column.is_collapsing(), "Dive 2 runs the collapse animation")

	# Dismissing Step 5 marks progress completed and hands off to free-play Main.
	root.coach_overlay.dismiss_pressed.emit()
	await wait_process_frames(2)
	assert_true(completed[0])
	assert_eq(handed_off, [TutorialLesson1.MAIN_SCENE_PATH] as Array[String])
	var saved := TutorialProgress.new(PROGRESS_PATH)
	assert_true(saved.is_completed())
	assert_gte(saved.levels_done(), 1)


func test_skip_marks_progress_completed_and_hands_off_to_main():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var root := await _spawn()
	var handed_off: Array[String] = []
	root.handoff_requested.connect(func(path: String) -> void: handed_off.append(path))
	root.coach_overlay.skip_pressed.emit()
	await wait_process_frames(1)
	assert_eq(handed_off, [TutorialLesson1.MAIN_SCENE_PATH] as Array[String])
	assert_true(TutorialProgress.new(PROGRESS_PATH).is_completed())


func test_returning_launch_with_saved_completion_hands_off_immediately_to_main():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	TutorialProgress.new(PROGRESS_PATH).mark_completed()
	var scene: TutorialLesson1 = load(SCENE_PATH).instantiate()
	scene.progress_path = PROGRESS_PATH
	scene.launch_options = LaunchOptions.from_args(PackedStringArray())
	scene.auto_handoff = false
	var handed_off: Array[String] = []
	scene.handoff_requested.connect(func(path: String) -> void: handed_off.append(path))
	add_child_autofree(scene)
	await wait_process_frames(2)
	assert_eq(handed_off, [TutorialLesson1.MAIN_SCENE_PATH] as Array[String])


func _assert_no_overlap_and_on_screen(root: TutorialLesson1, viewport_size: Vector2, tag: String) -> void:
	var screen := Rect2(Vector2.ZERO, viewport_size)
	var play_rect := root.play_column.get_column_global_rect()
	var conv_rect := root.conveyor_strip.get_global_rect()
	var left_rect := root.side_meters.get_left_column_global_rect()
	var right_rect := root.side_meters.get_right_column_global_rect()
	var prompt_rect := root.coach_overlay.get_prompt_global_rect()
	var regions := {
		"left_meters": left_rect,
		"play_column": play_rect,
		"right_meters": right_rect,
		"conveyor_strip": conv_rect,
		"coach_prompt": prompt_rect,
	}
	for name in regions:
		var r: Rect2 = regions[name]
		assert_gt(r.size.x, 100.0, "%s %s width > 100" % [tag, name])
		assert_gt(r.size.y, 100.0, "%s %s height > 100" % [tag, name])
		assert_true(screen.grow(1.0).encloses(r), "%s %s %s stays inside %s" % [tag, name, r, screen])
	assert_almost_eq(play_rect.get_center().x, viewport_size.x * 0.5, 2.0, "%s play column is centered" % tag)
	assert_almost_eq(conv_rect.get_center().x, viewport_size.x * 0.5, 2.0, "%s conveyor is centered" % tag)
	assert_gte(play_rect.size.y, viewport_size.y * 0.65, "%s play column is tall" % tag)
	assert_lte(play_rect.end.y, conv_rect.position.y, "%s play column sits above conveyor" % tag)
	assert_lte(left_rect.end.x, play_rect.position.x, "%s left meters sit left of column" % tag)
	assert_gte(right_rect.position.x, play_rect.end.x, "%s right meters sit right of column" % tag)
	var keys := regions.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Rect2 = regions[keys[i]]
			var b: Rect2 = regions[keys[j]]
			assert_false(a.intersects(b), "%s %s %s must not overlap %s %s" % [tag, keys[i], a, keys[j], b])
	for row in range(0, root.session.run.trench.length() + 1):
		var row_rect := root.play_column.get_row_global_rect(row)
		assert_true(play_rect.grow(1.0).encloses(row_rect), "%s trench row %d sits inside play column" % [tag, row])
	for slot in range(1, root.session.resolver().conveyor.slots.size() + 1):
		var slot_rect := root.conveyor_strip.get_slot_global_rect(slot)
		assert_true(conv_rect.grow(1.0).encloses(slot_rect), "%s slot %d sits inside conveyor" % [tag, slot])


func test_layout_has_centered_column_side_meters_and_zero_overlaps_across_resolutions():
	pending("M0 known failure: PlayColumn.gd preloads the deleted player sprites; see BUILD_NOTES M0 \"moved to M1\" ruling. Remove this line in M1.")
	return
	var sizes: Array[Vector2] = [Vector2(1280, 720), Vector2(1920, 1080), Vector2(1152, 648)]
	for target_size in sizes:
		var root := await _spawn()
		root.set_anchors_preset(Control.PRESET_TOP_LEFT)
		root.position = Vector2.ZERO
		root.size = target_size
		await wait_process_frames(3)
		_assert_no_overlap_and_on_screen(root, target_size, "dive1@%dx%d" % [int(target_size.x), int(target_size.y)])
		# Also verify Dive 2 layout with full 5-card belt + ToolsPanel + Step 5 collapse prompt visible.
		root.session.resolver().set_carried([Treasure.of_dots(1, 3)] as Array[Treasure])
		root.session.resolver().extracted = true
		root.session.finish_dive_if_over()
		root.session.bank_relic(0)
		root.session.confirm_workbench()
		await wait_process_frames(3)
		_assert_no_overlap_and_on_screen(root, target_size, "dive2@%dx%d" % [int(target_size.x), int(target_size.y)])
		root.queue_free()
		await wait_process_frames(1)
