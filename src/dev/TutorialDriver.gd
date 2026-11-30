class_name TutorialDriver
extends Node

## Dev tool: plays the five tutorial beats through the real session calls and saves
## a 2x screenshot of each. Start with:
## godot res://src/ui/Main.tscn -- --tutorial-shots=/some/dir

var _session: GameSession
var _dir: String
var _count: int = 0


func setup(game: GameSession, shots_dir: String) -> void:
	_session = game
	_dir = shots_dir
	DirAccess.make_dir_recursive_absolute(_dir)
	_play.call_deferred()


func _play() -> void:
	await _settle(4)
	await _shot("step1-belt-spotlight")
	_session.tap_card(3)
	await _settle(3)
	await _shot("step1-propellers-preview")
	_session.tap_destination(_destination(3))
	await _settle(8)
	await _shot("step2-slide")
	_session.tutorial.dismiss()
	await _settle(3)
	await _shot("step3-pickup")
	_session.tap_card(3)
	_session.tap_card(3)
	await _settle(3)
	_session.resolver().o2 = 14
	_retreat()
	await _settle(4)
	await _shot("step4-low-air")
	_session.tutorial.dismiss()
	_session.resolver().depth = 1
	_session.planner.tap_card(_session.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1)
	var home: TurnPlanner.Destination = _session.planner.destinations().filter(func(d): return d.is_submarine)[0]
	_session.tap_destination(home)
	await _settle(4)
	await _shot("intermission-reward-draft")
	_session.choose_reward(0)
	await _settle(4)
	_session.choose_offer([0] as Array[int])
	await get_tree().create_timer(1.0).timeout
	await _shot("step5-collapse-animating")
	await get_tree().create_timer(2.2).timeout
	await _shot("step5-collapse-done")
	get_tree().quit()


func _retreat() -> void:
	var slot := _session.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
	_session.tap_card(slot)
	var up := _destination(_session.resolver().depth - 1)
	_session.tap_destination(up)


func _destination(depth: int) -> TurnPlanner.Destination:
	return _session.planner.destinations().filter(func(d: TurnPlanner.Destination) -> bool: return d.depth == depth)[0]


func _settle(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	image.resize(540, 960, Image.INTERPOLATE_NEAREST)
	_count += 1
	image.save_png("%s/%02d-%s.png" % [_dir, _count, label])
