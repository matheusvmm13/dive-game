class_name TutorialDriver
extends ShotDriver

## Dev tool: plays the five tutorial beats through the real session calls and saves
## a 2x screenshot of each. Start with:
## godot res://src/ui/StageShell.tscn -- --tutorial-shots=/some/dir

func setup(game: GameSession, shots_dir: String) -> void:
	_prepare(game, shots_dir)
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
	await _shot("salvage-press-lesson")
	_session.tutorial.dismiss()
	_session.melt_relic(0)
	_session.pick_melt(0, 0)
	_session.confirm_workbench()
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
