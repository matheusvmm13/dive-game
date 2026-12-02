class_name TurnMachine
extends RefCounted

## One player turn after the oxygen drain (locked rules §1): step 2 power_cells and
## a gadget, step 3 card or flush, step 4 belt shift, step 5 tile triggers. It then
## starts the next turn (step 1 drain) so the dive is always ready for input, or over.
##
## `simulate` previews an action on a clone and never touches the dive. `execute`
## proves the action on a clone first, so a refused turn (gadget included) leaves
## the real dive exactly as it was, then runs the same machine on the real dive.
## `run` mutates the dive it is given and may leave it half changed when a phase
## refuses, so call it only through these two.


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
	var on_draw := func(draw_count: int, keep_count: int) -> void: report.gadget_draws.append(Vector2i(draw_count, keep_count))
	var on_reveal := func(tiles: Array[TrenchTile]) -> void: report.revealed_count += tiles.size()
	dive.gadgets_drawn.connect(on_draw)
	dive.tiles_revealed.connect(on_reveal)
	_phases(dive, action, report)
	dive.gadgets_drawn.disconnect(on_draw)
	dive.tiles_revealed.disconnect(on_reveal)
	return report


static func _phases(dive: TurnResolver, action: TurnAction, report: TurnReport) -> void:
	if dive.is_over():
		_refuse(report, TurnReport.REASON_DIVE_OVER)
		return
	if not _targets_exist(dive, action):
		_refuse(report, TurnReport.REASON_TARGET)
		return

	# Step 2: gadget (power_cells are spent with the card below).
	if action.gadget_id != "" and not dive.use_gadget(action.gadget_id, _gadget_target(dive, action)):
		_refuse(report, TurnReport.REASON_GADGET)
		return

	# Lane choice at a fork (part of where this turn's movement goes).
	if action.fork_index >= 0 and not dive.choose_lane(action.fork_index, action.fork_lane):
		_refuse(report, TurnReport.REASON_TARGET)
		return

	# Steps 3 and 4: card or flush, then the belt shift.
	if not _play(dive, action, report):
		return
	report.depth_after_action = dive.depth
	if dive.extracted:
		_finish(dive, report)
		return

	# Step 5: tile triggers.
	dive.resolve_tiles()
	report.pushed_by_current = absi(dive.depth - report.depth_after_action)
	if dive.extracted:
		_finish(dive, report)
		return

	# Next turn, step 1.
	dive.end_turn()
	report.o2_drain = dive.next_turn_drain()
	dive.begin_turn()
	_finish(dive, report)


static func _play(dive: TurnResolver, action: TurnAction, report: TurnReport) -> bool:
	var slot_count := dive.conveyor.slots.size()
	if action.kind == TurnAction.Kind.FLUSH:
		if not dive.conveyor.can_flush(action.slot) or action.power_cells != 0:
			_refuse(report, TurnReport.REASON_FLUSH, "Only slots 3-5 can be flushed, without Power Cells")
			return false
		dive.conveyor.flush(action.slot)
		return true
	if action.slot < 1 or action.slot > slot_count:
		_refuse(report, TurnReport.REASON_CARD, "No such conveyor slot")
		return false
	if dive.conveyor.slots[action.slot - 1] != action.card_id():
		_refuse(report, TurnReport.REASON_CARD, "That card is not in slot %d" % action.slot)
		return false
	if not dive.conveyor.can_spend_power_cells(action.power_cells):
		_refuse(report, TurnReport.REASON_POWER_CELLS, "Not enough Power Cells")
		return false
	var strength := dive.conveyor.effective_strength(action.slot, action.power_cells)
	var problem := _card_problem(dive, action, strength)
	if problem != "":
		_refuse(report, TurnReport.REASON_CARD, problem)
		return false
	dive.conveyor.try_spend_power_cells(action.power_cells)
	var o2_before := dive.o2
	_apply_card(dive, action, strength)
	if action.kind == TurnAction.Kind.REBREATHER:
		report.o2_restored = dive.o2 - o2_before
	dive.conveyor.play_card(action.slot)
	return true


static func _card_problem(dive: TurnResolver, action: TurnAction, strength: int) -> String:
	match action.kind:
		TurnAction.Kind.PROPELLERS:
			return PropellersCard.check(dive, strength, action.direction, action.spaces)
		TurnAction.Kind.TOW_CABLE:
			return TowCableCard.check(dive, strength, action.spaces)
		TurnAction.Kind.SALVAGE:
			if action.pick_up:
				return SalvageCard.pickup_check(dive, strength)
			return SalvageCard.drop_check(dive, action.drop_index)
	return ""


static func _apply_card(dive: TurnResolver, action: TurnAction, strength: int) -> void:
	match action.kind:
		TurnAction.Kind.PROPELLERS:
			PropellersCard.play(dive, strength, action.direction, action.spaces)
		TurnAction.Kind.TOW_CABLE:
			TowCableCard.play(dive, strength, action.spaces)
		TurnAction.Kind.SALVAGE:
			if action.pick_up:
				SalvageCard.play_pickup(dive, strength)
			else:
				SalvageCard.play_drop(dive, strength, action.drop_index)
		TurnAction.Kind.REBREATHER:
			RebreatherCard.play(dive, strength)
		TurnAction.Kind.SONAR:
			SonarCard.play(dive, strength)


static func _gadget_target(dive: TurnResolver, action: TurnAction) -> GadgetTarget:
	var target := GadgetTarget.new()
	target.slot = action.gadget_slot
	if action.gadget_treasure >= 0:
		target.treasure = dive.carried[action.gadget_treasure]
	target.tile = dive.trench.tile_at(action.gadget_tile)
	return target


static func _targets_exist(dive: TurnResolver, action: TurnAction) -> bool:
	if action.gadget_tile < -1 or action.gadget_tile == 0 or action.gadget_tile > dive.trench.length():
		return false
	for index in [action.gadget_treasure]:
		if index < -1 or index >= dive.carried.size():
			return false
	return true


static func _refuse(report: TurnReport, reason: String, detail: String = "") -> void:
	report.legal = false
	report.reason = reason
	report.detail = detail


static func _finish(dive: TurnResolver, report: TurnReport) -> void:
	report.outcome = dive.outcome()
	report.depth = dive.depth
	report.o2 = dive.o2
	report.power_cells = dive.conveyor.power_cells
