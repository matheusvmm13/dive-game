class_name TurnMachine
extends RefCounted

## The single-turn state machine (GDD §1): Phase 0 start and Submarine Lock,
## Phase 1 gadget, Phase 2 card or recycle, Phase 3 environment, Phase 4 oxygen,
## Phase 5 turn end.
##
## `simulate` previews an action on a clone and never touches the dive.
## `execute` proves the action on a clone first, so a refused turn (gadget
## included) leaves the real dive exactly as it was, then runs the same machine
## on the real dive. `run` mutates the dive it is given and may leave it half
## changed when a phase refuses, so call it only through these two.


static func simulate(dive: TurnResolver, action: TurnAction) -> TurnReport:
	return run(DiveClone.of(dive), action)


static func execute(dive: TurnResolver, action: TurnAction) -> TurnReport:
	var preview := simulate(dive, action)
	if not preview.legal:
		preview.after = dive
		return preview
	return run(dive, action)


static func run(dive: TurnResolver, action: TurnAction) -> TurnReport:
	var report := TurnReport.new()
	report.after = dive
	var on_draw := func(draw_count: int, keep_count: int): report.gadget_draws.append(Vector2i(draw_count, keep_count))
	var on_reveal := func(tiles: Array[TrenchTile]): report.revealed_count += tiles.size()
	dive.gadgets_drawn.connect(on_draw)
	dive.tiles_revealed.connect(on_reveal)
	_phases(dive, action, report)
	dive.gadgets_drawn.disconnect(on_draw)
	dive.tiles_revealed.disconnect(on_reveal)
	return report


static func _phases(dive: TurnResolver, action: TurnAction, report: TurnReport) -> void:
	# Phase 0
	if dive.extracted or dive.blacked_out:
		_refuse(report, TurnReport.REASON_DIVE_OVER)
		return
	if dive.depth == 0 and not _is_first_descent(action):
		_refuse(report, TurnReport.REASON_SUBMARINE_LOCK)
		return
	var flat := dive.trench.flat_tiles()
	if not _targets_exist(dive, action, flat):
		_refuse(report, TurnReport.REASON_TARGET)
		return

	# Phase 1
	if action.gadget_id != "" and not dive.use_gadget(action.gadget_id, _gadget_target(dive, action, flat)):
		_refuse(report, TurnReport.REASON_GADGET)
		return

	# Phase 2
	if not _play(dive, action, flat):
		_refuse(report, TurnReport.REASON_CARD)
		return
	report.depth_after_action = dive.depth
	if dive.extracted:
		_finish(dive, report, TurnResolver.OUTCOME_EXTRACTED)
		return

	# Phase 3
	dive.resolve_environment()
	report.pushed_by_current = dive.depth - report.depth_after_action
	if dive.extracted:
		_finish(dive, report, TurnResolver.OUTCOME_EXTRACTED)
		return

	# Phase 4
	report.o2_drain = dive.pending_drain()
	var outcome := dive.apply_oxygen_drain()
	if outcome == TurnResolver.OUTCOME_BLACKOUT:
		_finish(dive, report, outcome)
		return

	# Phase 5
	dive.end_turn()
	_finish(dive, report, TurnResolver.OUTCOME_OK)


## Phase 0 rule: at Depth 0 the player must play Propellers down at least one
## row (optionally preceded by a gadget).
static func _is_first_descent(action: TurnAction) -> bool:
	return action.kind == TurnAction.Kind.PROPELLERS and action.direction == Direction.DOWN and action.spaces >= 1


static func _play(dive: TurnResolver, action: TurnAction, flat: Array[TrenchTile]) -> bool:
	match action.kind:
		TurnAction.Kind.PROPELLERS:
			return dive.play_propellers(action.slot, action.batteries, action.direction, action.spaces)
		TurnAction.Kind.TOW_CABLE:
			return dive.play_tow_cable(action.slot, action.batteries, action.spaces, action.quick_hook)
		TurnAction.Kind.SALVAGE:
			return dive.play_salvage(action.slot, action.batteries, action.grab, _carried_at(dive, action.drop_indices),
				_tile_at(flat, action.from_tile), _tile_at(flat, action.second_tile))
		TurnAction.Kind.REBREATHER:
			return dive.play_rebreather(action.slot, action.batteries)
		TurnAction.Kind.SONAR:
			var targets: Array[TrenchTile] = []
			for index in action.scan_tiles:
				targets.append(flat[index])
			return dive.play_sonar(action.slot, action.batteries, targets, action.nudge_slot)
		TurnAction.Kind.RECYCLE:
			return dive.conveyor.recycle(action.slot, dive.depth)
	return false


static func _gadget_target(dive: TurnResolver, action: TurnAction, flat: Array[TrenchTile]) -> GadgetTarget:
	var target := GadgetTarget.new()
	target.slot = action.gadget_slot
	if action.gadget_treasure >= 0:
		target.treasure = dive.carried[action.gadget_treasure]
	target.tile = _tile_at(flat, action.gadget_tile)
	return target


static func _targets_exist(dive: TurnResolver, action: TurnAction, flat: Array[TrenchTile]) -> bool:
	var tile_indices: Array[int] = [action.from_tile, action.second_tile, action.gadget_tile]
	tile_indices.append_array(action.scan_tiles)
	for index in tile_indices:
		if index < -1 or index >= flat.size():
			return false
	var treasure_indices: Array[int] = [action.gadget_treasure]
	treasure_indices.append_array(action.drop_indices)
	for index in treasure_indices:
		if index < -1 or index >= dive.carried.size():
			return false
	return true


static func _tile_at(flat: Array[TrenchTile], index: int) -> TrenchTile:
	return flat[index] if index >= 0 else null


static func _carried_at(dive: TurnResolver, indices: Array[int]) -> Array[Treasure]:
	var picked: Array[Treasure] = []
	for index in indices:
		picked.append(dive.carried[index])
	return picked


static func _refuse(report: TurnReport, reason: String) -> void:
	report.legal = false
	report.reason = reason


static func _finish(dive: TurnResolver, report: TurnReport, outcome: String) -> void:
	report.outcome = outcome
	report.depth = dive.depth
	report.o2 = dive.o2
	report.batteries = dive.conveyor.batteries
