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
	assert_eq(root.session.run.trench.length(), TutorialLevel.LAYOUT.size())
	assert_eq(root.session.tutorial.prompt().step, TutorialCoach.Step.BELT)


func test_full_five_step_lesson_one_flow_collapses_on_dive_two_and_hands_off_to_main():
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
	var root := await _spawn()
	var handed_off: Array[String] = []
	root.handoff_requested.connect(func(path: String) -> void: handed_off.append(path))
	root.coach_overlay.skip_pressed.emit()
	await wait_process_frames(1)
	assert_eq(handed_off, [TutorialLesson1.MAIN_SCENE_PATH] as Array[String])
	assert_true(TutorialProgress.new(PROGRESS_PATH).is_completed())


func test_returning_launch_with_saved_completion_hands_off_immediately_to_main():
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
