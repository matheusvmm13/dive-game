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
	if UiMetrics.LEFT_RAIL.has_point(pos):
		var loot := UiMetrics.loot_at(pos)
		if loot >= 0 and coach.permits_tray():
			loot_tap(session, loot)
		return null
	var row := UiMetrics.row_at(pos, first_row)
	if row < 0 or not coach.permits_row(row):
		return null
	return trench_tap(session, row, UiMetrics.column_at(pos))


## Keyboard shortcuts on the diving screen: 1-5 tap that belt slot, Space or Enter
## confirm the previewed card. They route to exactly what a tap would do.
static func key_press(session: GameSession, keycode: Key) -> TurnReport:
	if session.screen != GameSession.SCREEN_DIVING or session.brief.visible or session.run.state.hand.has_pending_offer():
		return null
	var slot := slot_for_key(keycode)
	if slot > 0:
		return session.tap_card(slot) if session.tutorial.permits_slot(slot) else null
	if keycode == KEY_SPACE or keycode == KEY_ENTER or keycode == KEY_KP_ENTER:
		return confirm_tap(session) if session.planner.is_confirmable() else null
	return null


## The belt slot (1-5) a number key names, or 0.
static func slot_for_key(keycode: Key) -> int:
	if keycode >= KEY_1 and keycode <= KEY_5:
		return keycode - KEY_0
	if keycode >= KEY_KP_1 and keycode <= KEY_KP_5:
		return keycode - KEY_KP_0
	return 0


## Returns true when the tap started the next dive.
static func intermission_tap(session: GameSession, pos: Vector2) -> bool:
	return UiMetrics.continue_hit(pos) and session.continue_from_intermission()


## A tap on the Salvage Press. Returns true when it changed anything (a prompt tap,
## a bank or melt, a pick, Bank All, or CONFIRM).
static func workbench_tap(session: GameSession, pos: Vector2) -> bool:
	if session.tutorial.handle_panel_tap(pos):
		return true
	if not session.has_workbench():
		return false
	var count := mini(session.workbench().relic_count(), WorkbenchModel.MAX_ROWS)
	if UiMetrics.bench_confirm_rect().has_point(pos):
		return session.confirm_workbench()
	if UiMetrics.bench_bank_all_rect().has_point(pos):
		session.bank_undecided()
		return true
	var option := UiMetrics.bench_tray_at(pos)
	if option >= 0:
		return session.bench_focus >= 0 and session.pick_melt(session.bench_focus, option)
	var banked := UiMetrics.bench_bank_at(pos, count)
	if banked >= 0:
		return session.bank_relic(banked)
	var melted := UiMetrics.bench_melt_at(pos, count)
	if melted >= 0:
		return session.melt_relic(melted)
	var row := UiMetrics.bench_row_at(pos, count)
	if row >= 0 and session.workbench().choice_of(row) == Workbench.Choice.MELT:
		session.bench_focus = row
		return true
	return false


static func result_tap(session: GameSession, pos: Vector2) -> void:
	var buttons := ResultModel.from(session).buttons
	var index := UiMetrics.result_button_at(pos, buttons.size())
	if index < 0:
		return
	if buttons[index].action == ResultModel.Action.RETRY:
		session.retry_level()
	else:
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
