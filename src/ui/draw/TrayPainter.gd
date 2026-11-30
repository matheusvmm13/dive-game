class_name TrayPainter
extends RefCounted

## The gadget tray (free, single-use, no belt shift) and the battery boost buttons.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, time: float) -> void:
	var planner := session.planner
	UiKit.bevel(ci, UiMetrics.TRAY, UiKit.PANEL, Color(1, 1, 1, 0.08), Color(0, 0, 0, 0.5))
	UiKit.text(ci, Vector2(7, UiMetrics.TRAY.position.y + 10), "GADGETS", 8, UiKit.DIM)
	for i in 3:
		_gadget(ci, session, i, time)
	_batteries(ci, hud, planner)
	var label := TapRouter.mode_label(session)
	if label != "":
		UiKit.button(ci, UiMetrics.mode_button_rect(), label, true, false, 8)
	else:
		var hint := _hint(session, hud)
		UiKit.paragraph(ci, Vector2(114, UiMetrics.TRAY.position.y + 37), hint, 8, UiKit.INK if (session.planner.gadget_id != "" or session.planner.flushing) else Color(1, 1, 1, 0.4), 150.0)


static func _hint(session: GameSession, hud: HudModel) -> String:
	if session.planner.flushing:
		return FlushLabels.hint(session.planner.slot)
	if session.planner.gadget_id != "":
		return DisplayNames.gadget_hint(session.planner.gadget_id).to_upper()
	if not session.run.state.hand.gadgets.is_empty():
		return "TAP A GADGET TO ARM IT"
	return "BATTERY: +1 POWER EACH"


static func _gadget(ci: CanvasItem, session: GameSession, index: int, time: float) -> void:
	var rect := UiMetrics.gadget_rect(index)
	var hand := session.run.state.hand.gadgets
	if index >= hand.size():
		ci.draw_rect(rect, Color("#0D1526"))
		ci.draw_rect(rect, Color("#1B2A44"), false, 1.0)
		UiKit.text_in(ci, rect, "-", 8, Color("#2A3B5C"))
		return
	var id := hand[index]
	var armed := session.planner.gadget_id == id
	var pulse := 0.6 + 0.4 * sin(time * 7.0)
	UiKit.bevel(ci, rect, Color("#2563EB") if armed else Color("#1E3A5F"))
	ci.draw_rect(rect, Color(UiKit.GOLD, pulse) if armed else UiKit.GOOD, false, 1.0)
	UiKit.bolt(ci, rect.position + Vector2(rect.size.x / 2.0, 11), 6.0, UiKit.GOLD if armed else UiKit.INK)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, rect.size.y - 15), Vector2(rect.size.x, 12)), DisplayNames.gadget_initials(id), 8, UiKit.INK)


static func _batteries(ci: CanvasItem, hud: HudModel, planner: TurnPlanner) -> void:
	for spend in range(1, UiMetrics.MAX_BATTERY_BUTTONS + 1):
		UiKit.bolt_button(ci, UiMetrics.battery_button_rect(spend), "+%d" % spend, spend <= hud.batteries, planner.batteries == spend, 8)
