extends SceneTree

## Dev-only: plays the five Lesson 1 teaching beats and saves viewport stills.
##   xvfb-run -a godot --path . --resolution 1280x720 -s src/dev/Lesson1Stills.gd -- <out_dir>
## Needs a rendering driver (not --headless).

const SCENE_PATH := "res://src/ui/tutorial/TutorialLesson1.tscn"
const PROGRESS_PATH := "user://lesson1_stills.cfg"

var _out_dir := "/tmp/lesson1-stills"
var _root: TutorialLesson1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	DirAccess.remove_absolute(PROGRESS_PATH)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	image.save_png(path)
	print("saved ", path, " ", image.get_size())


func _run() -> void:
	_root = load(SCENE_PATH).instantiate()
	_root.progress_path = PROGRESS_PATH
	_root.launch_options = LaunchOptions.from_args(PackedStringArray())
	_root.auto_handoff = false
	root.add_child(_root)
	await _frames(4)
	var s := _root.session

	await _shot("tilemap-01-step1-belt-spotlight")

	_root.conveyor_strip.card_tapped.emit(3)
	await _frames(2)
	_root.play_column.row_tapped.emit(3, TrenchLayout.CENTRE)
	await _shot("tilemap-02-step1-propellers-preview")
	_root.play_column.row_tapped.emit(3, TrenchLayout.CENTRE)
	await _frames(10)
	await _shot("tilemap-03a-diver-swimming")
	await _frames(60)
	await _shot("tilemap-03-step2-slide")

	_root.coach_overlay.dismiss_pressed.emit()
	await _frames(3)
	await _shot("tilemap-04-step3-pickup")
	_root.conveyor_strip.card_tapped.emit(3)
	_root.conveyor_strip.card_tapped.emit(3)
	await _frames(70)

	s.resolver().o2 = 14
	var props_slot := s.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
	_root.conveyor_strip.card_tapped.emit(props_slot)
	_root.play_column.row_tapped.emit(2, TrenchLayout.CENTRE)
	_root.play_column.row_tapped.emit(2, TrenchLayout.CENTRE)
	await _frames(70)
	await _shot("tilemap-05-step4-low-air")
	_root.coach_overlay.dismiss_pressed.emit()

	s.resolver().depth = 1
	var up_slot := s.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
	_root.conveyor_strip.card_tapped.emit(up_slot)
	_root.play_column.row_tapped.emit(0, TrenchLayout.CENTRE)
	_root.play_column.row_tapped.emit(0, TrenchLayout.CENTRE)
	await _frames(70)
	await _shot("tilemap-06-salvage-press-modal")
	s.bank_relic(0)
	s.confirm_workbench()
	await _frames(20)
	await _shot("tilemap-07-step5-collapse-animating")
	await _frames(120)
	await _shot("tilemap-08-step5-collapse-done")
	quit()
