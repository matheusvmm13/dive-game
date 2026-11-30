class_name TapRouter
extends RefCounted

## Turns a tap on a screen region into planner/session calls. Scenes find out
## what was tapped (a slot, a tile, a tray button) and hand it here; whatever
## decision follows lives in this file where it can be tested.

const MAX_DROP_BUTTON := 3


static func conveyor_tap(session: GameSession, slot: int, recycle: bool) -> TurnReport:
	return session.tap_recycle(slot) if recycle else session.tap_card(slot)


## A tap on trench row `row`, column `column`. Row 0 is the submarine.
static func trench_tap(session: GameSession, row: int, column: int) -> TurnReport:
	var planner := session.planner
	if planner.gadget_needs() == TurnPlanner.NEED_TILE:
		for cell in TrenchLayout.cells(session.resolver()):
			if cell.depth == row and cell.column == column:
				planner.tap_tile(cell.flat_index)
		return null
	if planner.is_targeted():
		for destination in planner.destinations():
			if destination.depth == row and (destination.is_submarine or destination.column == column):
				return session.tap_destination(destination)
	planner.clear()
	return null


static func tray_tap(session: GameSession, kind: int, index: int) -> void:
	var planner := session.planner
	match kind:
		UiMetrics.BTN_GADGET:
			var hand := session.run.state.hand.gadgets
			if index >= 0 and index < hand.size():
				planner.toggle_gadget(hand[index])
		UiMetrics.BTN_BATTERY:
			planner.set_batteries(0 if planner.batteries == index else index)
		UiMetrics.BTN_MODE:
			_cycle_mode(planner)


static func loot_tap(session: GameSession, index: int) -> void:
	session.planner.tap_treasure(index)


static func confirm_tap(session: GameSession) -> TurnReport:
	return session.confirm()


## Label for the tray's mode button, blank when the selected card has no options.
static func mode_label(session: GameSession) -> String:
	var planner := session.planner
	if planner.recycling:
		return ""
	match planner.selected_card_id():
		ConveyorState.ID_SALVAGE:
			return "DROP %d" % planner.drop_count if planner.salvage_drop else "GRAB"
		ConveyorState.ID_TOW:
			if planner.quick_hook_available():
				match planner.quick_hook:
					ActionCards.QUICK_HOOK_GRAB:
						return "HOOK GRAB"
					ActionCards.QUICK_HOOK_BATTERY:
						return "HOOK ⚡"
				return "HOOK -"
	return ""


static func _cycle_mode(planner: TurnPlanner) -> void:
	match planner.selected_card_id():
		ConveyorState.ID_SALVAGE:
			if not planner.salvage_drop:
				planner.salvage_drop = true
				planner.drop_count = 1
			elif planner.drop_count < mini(MAX_DROP_BUTTON, planner.dive.carried.size()):
				planner.adjust_drop(1)
			else:
				planner.salvage_drop = false
				planner.drop_count = 1
		ConveyorState.ID_TOW:
			planner.cycle_quick_hook()
