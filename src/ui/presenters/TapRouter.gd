class_name TapRouter
extends RefCounted

## Turns a tap on a screen region into planner/session calls. Scenes find out
## what was tapped (a slot, a tile, a tray button) and hand it here; whatever
## decision follows lives in this file where it can be tested.

const MAX_DROP_BUTTON := 3


## One tap anywhere on the diving screen. The banner wins over the trench it
## floats on; otherwise the region under the finger decides.
static func screen_tap(session: GameSession, pos: Vector2, first_row: int) -> TurnReport:
	if UiMetrics.confirm_hit(pos) and session.planner.is_confirmable():
		return confirm_tap(session)
	if UiMetrics.CONVEYOR.has_point(pos):
		var tab := UiMetrics.recycle_tab_at(pos)
		if tab > 0:
			return conveyor_tap(session, tab, true)
		var slot := UiMetrics.slot_at(pos)
		return conveyor_tap(session, slot, false) if slot > 0 else null
	if UiMetrics.TRAY.has_point(pos):
		var button := UiMetrics.tray_hit(pos)
		if button.x >= 0:
			tray_tap(session, button.x, button.y)
		return null
	if UiMetrics.HUD.has_point(pos):
		var loot := UiMetrics.loot_at(pos)
		if loot >= 0:
			loot_tap(session, loot)
		return null
	var cell := UiMetrics.tile_at(pos, first_row)
	return trench_tap(session, cell.x, cell.y) if cell.x >= 0 else null


## Returns true when the tap bought something or started the next dive.
static func shop_tap(session: GameSession, pos: Vector2) -> bool:
	var hit := UiMetrics.shop_hit(pos)
	match hit.x:
		UiMetrics.SHOP_UPGRADE:
			return session.buy_upgrade(ConveyorState.DEFAULT_ORDER[hit.y])
		UiMetrics.SHOP_GEAR:
			return hit.y < session.shop_offers.size() and session.buy_gear(session.shop_offers[hit.y])
		UiMetrics.SHOP_NEXT:
			return session.continue_from_shop()
	return false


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
						return "HOOK BATT"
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
