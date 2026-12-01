class_name PolishDriver
extends ShotDriver

## Dev tool: stages the moments a playtester cares about in a normal level (every
## tile kind on screen, selecting, previewing, confirming, the belt slide, the air
## warnings, flush and gadgets, blackout, the Salvage Press, the result) and saves a screenshot
## of each. Start with: godot res://src/ui/StageShell.tscn -- --polish-shots=/some/dir


func setup(game: GameSession, shots_dir: String) -> void:
	_prepare(game, shots_dir)
	_play.call_deferred()


func _play() -> void:
	_session.restart(7)
	await _settle(6)
	await _shot("free-dive-start-every-tile-kind")
	_session.planner.tap_card(5)
	await _settle(4)
	await _shot("select-card-reachable-tiles")
	_session.planner.focus_destination(_destination(3))
	await _settle(4)
	await _shot("preview-tile-chips-confirm-cancel")
	_session.confirm()
	await _wait(0.12)
	await _shot("commit-belt-slide-and-air-floater")
	await _wait(0.8)
	await _shot("after-the-move")
	await _warnings()
	await _flush_and_gadget()
	await _endings()
	await _depth_ramp()
	await _tile_key()
	get_tree().quit()


## The first three free levels of one seed: 10, 14, then 18 tiles.
func _depth_ramp() -> void:
	for index in 3:
		_session.start_free_level(7, index)
		await _settle(6)
		await _shot("free-level-%d-%d-tiles" % [index, _session.run.trench.length()])


## Every tile kind on one clean sheet, wide and lane width.
func _tile_key() -> void:
	var sheet := BadgeSheet.new()
	get_parent().add_child(sheet)
	await _settle(4)
	await _shot("tile-key-every-kind-badges")
	sheet.queue_free()


func _warnings() -> void:
	var dive := _session.resolver()
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(3, 8)]
	dive.set_carried(loot)
	dive.o2 = 11
	_session.planner.clear()
	await _settle(4)
	await _shot("low-air-head-home")
	dive.o2 = 3
	await _settle(4)
	await _shot("blackout-next-turn-warning")
	dive.o2 = 18
	dive.set_carried([] as Array[Treasure])


func _flush_and_gadget() -> void:
	var dive := _session.resolver()
	dive.conveyor.batteries = 2
	dive.depth = 0
	_session.run.state.hand.add(Gadgets.SPARE_O2_CANISTER)
	_session.run.state.hand.add(Gadgets.REVERSE_GEAR)
	_session.planner.clear()
	_session.planner.tap_flush(4)
	await _settle(4)
	await _shot("flush-preview-cycle-slot-4")
	_session.planner.clear()
	_session.planner.tap_flush(5)
	await _settle(4)
	await _shot("flush-preview-battery-slot-5")
	_session.planner.clear()
	_session.planner.toggle_gadget(Gadgets.REVERSE_GEAR)
	_session.planner.set_batteries(1)
	await _settle(4)
	await _shot("gadget-armed-battery-boost")
	_session.planner.clear()


func _endings() -> void:
	var dive := _session.resolver()
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8), Treasure.of_dots(2, 5)]
	dive.set_carried(loot)
	dive.blacked_out = true
	_session.finish_dive_if_over()
	await _wait(0.9)
	await _shot("blackout-intermission")
	_session.continue_from_intermission()
	for depth in [1, 3, 5, 7]:
		var emptied := _session.run.trench.tile_at(depth)
		if emptied != null and emptied.is_mystery():
			emptied.take(emptied.treasures[0])
	_session.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	_session.resolver().extracted = true
	_session.finish_dive_if_over()
	await _wait(1.0)
	await _shot("surfaced-salvage-press")
	_session.melt_relic(0)
	_session.pick_melt(0, 0)
	_session.confirm_workbench()
	await _wait(0.6)
	await _shot("offer-keep-gadget")
	_session.choose_offer([0] as Array[int])
	await _wait(0.35)
	await _shot("collapse-between-dives-sand-fades")
	await _wait(0.9)
	await _shot("collapse-between-dives-tiles-slide-up")
	await _wait(2.0)
	_session.run.state.level = LevelConfig.new(1, 1)
	_session.resolver().set_carried([Treasure.of_dots(2, 5)] as Array[Treasure])
	_session.resolver().extracted = true
	_session.finish_dive_if_over()
	_session.bank_undecided()
	_session.confirm_workbench()
	await _wait(1.0)
	await _shot("result-quota-met")
