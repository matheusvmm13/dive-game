class_name LedgerDriver
extends ShotDriver

## Dev tool: stages the Brass Ledger Gauge in each state it has (empty, a ghost
## carried, uncertain relics, the last-dive warning, the level brief, the press, the
## Confirm slam, QUOTA MET) and saves a still of each under fixed names.
## Start with: godot res://src/ui/StageShell.tscn -- --ledger-shots=DIR


func setup(game: GameSession, shots_dir: String) -> void:
	_numbered = false
	_prepare(game, shots_dir)
	_play.call_deferred()


func _play() -> void:
	await _fresh(3, 27)
	await _shot("dive-empty")
	await _brief()
	await _fresh(3, 27)
	_session.run.state.research_points = 6
	_carry([Vector3i(3, 8, 1), Vector3i(4, 13, 1)])
	await _settle(4)
	await _shot("dive-ghost-carried")
	_carry([Vector3i(2, 5, 1), Vector3i(1, 2, 0), Vector3i(4, 13, 0)])
	await _settle(4)
	await _shot("dive-ghost-unknown-range")
	await _fresh(1, 27)
	_session.run.state.research_points = 11
	_carry([Vector3i(3, 8, 1)])
	await _settle(2)
	await _wait(0.25)
	await _shot("dive-last-dive-amber")
	await _press()
	await _endings()
	get_tree().quit()


func _fresh(dives: int, quota: int) -> void:
	_session.brief.enabled = false
	_session.brief.dismiss()
	_session.start_free_level(7, 0)
	_session.run.state.level = LevelConfig.new(dives, quota)
	await _settle(6)


func _carry(relics: Array) -> void:
	var loot: Array[Treasure] = []
	for entry in relics:
		var treasure := Treasure.of_dots(entry.x, entry.y)
		treasure.known = entry.z == 1
		loot.append(treasure)
	_session.resolver().set_carried(loot)


func _brief() -> void:
	_session.brief.enabled = true
	_session.start_free_level(7, 0)
	await _settle(4)
	await _shot("level-brief-slip")
	_session.brief.tick(LevelBrief.READ_TIME)
	_session.brief.tick(LevelBrief.SLIDE_TIME * 0.5)
	await _settle(3)
	await _shot("level-brief-sliding-to-gauge")
	_session.brief.enabled = false
	_session.brief.dismiss()


func _press() -> void:
	await _fresh(3, 27)
	_session.run.state.research_points = 6
	_carry([Vector3i(3, 8, 1), Vector3i(4, 13, 1), Vector3i(1, 3, 1)])
	_session.resolver().extracted = true
	_session.finish_dive_if_over()
	await _wait(0.5)
	_session.bank_relic(1)
	_session.melt_relic(0)
	_session.pick_melt(0, 0)
	_session.bank_relic(2)
	await _wait(0.3)
	await _shot("press-ghost-pending-banks")
	_session.confirm_workbench()
	await _wait(0.06)
	await _shot("dive-after-confirm-slam")
	await _wait(1.0)
	await _shot("dive-after-confirm-gold")


func _endings() -> void:
	await _fresh(2, 20)
	_session.run.state.research_points = 11
	_carry([Vector3i(4, 13, 1)])
	_session.resolver().extracted = true
	_session.finish_dive_if_over()
	await _wait(0.4)
	_session.bank_undecided()
	_session.confirm_workbench()
	await _wait(0.12)
	await _shot("result-quota-met-slam")
	await _wait(1.2)
	await _shot("result-quota-met-stamped")
	await _fresh(2, 40)
	_session.run.state.research_points = 12
	_carry([Vector3i(3, 8, 1), Vector3i(2, 5, 0)])
	_session.resolver().blacked_out = true
	_session.finish_dive_if_over()
	await _wait(0.6)
	await _shot("blackout-continue-gold-only")
