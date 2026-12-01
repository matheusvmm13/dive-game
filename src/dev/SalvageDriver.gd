class_name SalvageDriver
extends ShotDriver

## Dev tool: stages the Salvage Press and the two blackout endings and saves a still of
## each under fixed names. Start with: godot res://src/ui/StageShell.tscn -- --salvage-shots=DIR


func setup(game: GameSession, shots_dir: String) -> void:
	_numbered = false
	_prepare(game, shots_dir)
	_play.call_deferred()


func _play() -> void:
	await _press()
	await _lesson_prompt()
	await _endings()
	get_tree().quit()


func _surface_with(points: Array) -> void:
	var loot: Array[Treasure] = []
	for dots_and_points in points:
		loot.append(Treasure.of_dots(dots_and_points.x, dots_and_points.y))
	_session.resolver().set_carried(loot)
	_session.resolver().extracted = true
	_session.finish_dive_if_over()


func _press() -> void:
	_session.restart(7)
	_session.run.state.level = LevelConfig.new(3, 27)
	_session.run.state.research_points = 6
	await _settle(4)
	_surface_with([Vector2i(2, 5), Vector2i(4, 13), Vector2i(5, 19), Vector2i(1, 3)])
	await _wait(0.6)
	await _shot("workbench-undecided")
	_session.bank_relic(2)
	_session.melt_relic(0)
	await _wait(0.3)
	await _shot("workbench-bank-and-common-melt-tray")
	_session.pick_melt(0, 1)
	_session.melt_relic(1)
	await _wait(0.3)
	await _shot("workbench-better-melt-tray")
	_session.pick_melt(1, 0)
	_session.bank_relic(3)
	await _wait(0.3)
	await _shot("workbench-ready-to-confirm")
	_session.confirm_workbench()
	await _settle(4)


func _lesson_prompt() -> void:
	_session.start_tutorial(1)
	await _settle(4)
	_session.resolver().set_carried([Treasure.of_dots(1, 3)] as Array[Treasure])
	_session.resolver().extracted = true
	_session.finish_dive_if_over()
	await _wait(0.6)
	await _shot("workbench-tutorial-prompt")


func _endings() -> void:
	_session.start_free_level(7, 0)
	_session.run.state.level = LevelConfig.new(3, 27)
	await _settle(4)
	var dive := _session.resolver()
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8), Treasure.of_dots(2, 5)]
	dive.set_carried(loot)
	dive.blacked_out = true
	_session.finish_dive_if_over()
	await _wait(0.9)
	await _shot("blackout-continue")
	_session.start_free_level(7, 0)
	_session.run.state.level = LevelConfig.new(1, 27)
	await _settle(4)
	dive = _session.resolver()
	loot = [Treasure.of_dots(4, 13), Treasure.of_dots(3, 8)]
	dive.set_carried(loot)
	dive.blacked_out = true
	_session.finish_dive_if_over()
	await _wait(1.0)
	await _shot("blackout-run-end")
	_session.start_free_level(7, 0)
	_session.run.state.level = LevelConfig.new(1, 27)
	await _settle(4)
	_surface_with([Vector2i(3, 8), Vector2i(2, 5)])
	_session.bank_undecided()
	_session.confirm_workbench()
	await _wait(1.0)
	await _shot("quota-failed")
	_session.start_free_level(7, 0)
	_session.run.state.level = LevelConfig.new(1, 12)
	await _settle(4)
	_surface_with([Vector2i(4, 13), Vector2i(2, 5)])
	_session.bank_undecided()
	_session.confirm_workbench()
	await _wait(1.0)
	await _shot("quota-met")
