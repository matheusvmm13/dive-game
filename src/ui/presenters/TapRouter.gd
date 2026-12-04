class_name TapRouter
extends RefCounted

## Turns a tap on the shaft, the tool hand or the satchel into planner/session calls.
## Scenes find out what was tapped and hand it here; whatever decision follows lives
## in this file where it can be tested.

const MAX_DROP_CHOICES := 3
const BTN_GADGET := 0
const BTN_POWER_CELL := 1
const BTN_MODE := 2


## A tap on trench row `row` (0 is the submarine). On a fork row the column says which
## lane; a plain row answers to any column.
static func trench_tap(session: GameSession, row: int, column: int = TrenchLayout.CENTRE) -> TurnReport:
	var planner := session.planner
	if planner.tool_needs() == TurnPlanner.NEED_TILE:
		planner.tap_tile(TrenchLayout.depth_at(session.resolver(), row, column))
		return null
	if planner.is_targeted():
		for destination in planner.destinations():
			if destination.row == row and (destination.column == TrenchLayout.CENTRE or destination.column == column or column == TrenchLayout.CENTRE):
				if planner.is_focus(destination):
					return session.tap_destination(destination)
				planner.focus_destination(destination)
				return null
	planner.clear()
	return null


static func tray_tap(session: GameSession, kind: int, index: int) -> void:
	var planner := session.planner
	match kind:
		BTN_GADGET:
			var hand := session.run.state.hand.tools
			if index >= 0 and index < hand.size():
				planner.toggle_tool(hand[index])
		BTN_POWER_CELL:
			planner.set_power_cells(0 if planner.power_cells == index else index)
		BTN_MODE:
			_cycle_mode(planner)


static func loot_tap(session: GameSession, bubble_index: int) -> void:
	var bubbles := HudModel.from(session).bubbles
	if bubble_index >= 0 and bubble_index < bubbles.size():
		session.planner.tap_treasure(bubbles[bubble_index].carried_index)


static func confirm_tap(session: GameSession) -> TurnReport:
	return session.confirm()


## Label for the tray's mode button, blank when the selected card has no options.
static func mode_label(session: GameSession) -> String:
	var planner := session.planner
	if planner.flushing or planner.selected_card_id() != ConveyorState.ID_SALVAGE:
		return ""
	return "DROP (tap loot)" if planner.salvage_drop else "PICK UP"


static func _cycle_mode(planner: TurnPlanner) -> void:
	if not planner.flushing and planner.selected_card_id() == ConveyorState.ID_SALVAGE:
		planner.toggle_salvage_mode()
