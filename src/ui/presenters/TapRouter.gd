class_name TapRouter
extends RefCounted

## Turns a tap on a screen region into planner/session calls. Scenes find out what
## was tapped (a slot, a tile, a tray button) and hand it here; whatever decision
## follows lives in this file where it can be tested.

const MAX_DROP_CHOICES := 3


## One tap anywhere on the diving screen. The banner wins over the trench it
## floats on; otherwise the region under the finger decides.
static func screen_tap(session: GameSession, pos: Vector2, first_row: int) -> TurnReport:
	var coach := session.tutorial
	if coach.handle_panel_tap(pos):
		return null
	if UiMetrics.confirm_hit(pos) and session.planner.is_confirmable():
		return confirm_tap(session)
	if UiMetrics.cancel_hit(pos) and session.planner.has_selection():
		if coach.permits_tray():
			session.planner.clear()
		return null
	if UiMetrics.CONVEYOR.has_point(pos):
		var tab := UiMetrics.flush_tab_at(pos)
		if tab > 0:
			return session.tap_flush(tab) if coach.permits_flush() else null
		var slot := UiMetrics.slot_at(pos)
		return session.tap_card(slot) if slot > 0 and coach.permits_slot(slot) else null
	if UiMetrics.TRAY.has_point(pos):
		var button := UiMetrics.tray_hit(pos)
		if button.x >= 0 and coach.permits_tray():
			tray_tap(session, button.x, button.y)
		return null
	if UiMetrics.HUD.has_point(pos):
		var loot := UiMetrics.loot_at(pos)
		if loot >= 0 and coach.permits_tray():
			loot_tap(session, loot)
		return null
	var row := UiMetrics.row_at(pos, first_row)
	if row < 0 or not coach.permits_row(row):
		return null
	return trench_tap(session, row, UiMetrics.column_at(pos))


## Returns true when the tap picked a reward or started the next dive.
static func intermission_tap(session: GameSession, pos: Vector2) -> bool:
	if session.has_draft():
		var index := UiMetrics.reward_at(pos)
		return index >= 0 and session.choose_reward(index)
	return UiMetrics.continue_hit(pos) and session.continue_from_intermission()


static func result_tap(session: GameSession, pos: Vector2) -> void:
	if UiMetrics.result_button_hit(pos):
		session.new_run()


## Returns true once the offer has been resolved.
static func offer_tap(model: OfferModel, pos: Vector2) -> bool:
	var option := UiMetrics.offer_option_at(pos)
	if option >= 0:
		model.toggle_keep(option)
		return false
	var slot := UiMetrics.offer_hand_at(pos)
	if slot >= 0:
		model.toggle_discard(slot)
		return false
	return UiMetrics.offer_done_hit(pos) and model.finish()


## A tap on trench row `row` (0 is the submarine). On a fork row the column says which
## lane; a plain row answers to any column.
static func trench_tap(session: GameSession, row: int, column: int = TrenchLayout.CENTRE) -> TurnReport:
	var planner := session.planner
	if planner.gadget_needs() == TurnPlanner.NEED_TILE:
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
		UiMetrics.BTN_GADGET:
			var hand := session.run.state.hand.gadgets
			if index >= 0 and index < hand.size():
				planner.toggle_gadget(hand[index])
		UiMetrics.BTN_BATTERY:
			planner.set_batteries(0 if planner.batteries == index else index)
		UiMetrics.BTN_MODE:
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
