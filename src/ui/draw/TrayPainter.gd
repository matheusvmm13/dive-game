class_name TrayPainter
extends RefCounted

## The tool tray (free, single-use, no belt shift) and the power_cell boost buttons.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, time: float) -> void:
	var planner := session.planner
	UiKit.plate(ci, UiMetrics.TRAY, false)
	if hud.show_tools:
		UiKit.text(ci, Vector2(7, UiMetrics.TRAY.position.y + 10), "GADGETS", 8, UiKit.DIM)
		for i in 3:
			_tool(ci, session, i, time)
	if hud.show_power_cells:
		_power_cells(ci, hud, planner)
	var label := TapRouter.mode_label(session)
	if label != "":
		UiKit.button(ci, UiMetrics.mode_button_rect(), label, true, false, 8)
	else:
		var hint := _hint(session, hud)
		if hint != "":
			UiKit.paragraph(ci, Vector2(114, UiMetrics.TRAY.position.y + 37), hint, 8, UiKit.INK if (session.planner.tool_id != "" or session.planner.flushing) else UiKit.DIM, 150.0)


static func _hint(session: GameSession, hud: HudModel) -> String:
	if session.planner.flushing:
		return FlushLabels.hint(session.planner.slot)
	if session.planner.tool_id != "":
		return DisplayNames.tool_hint(session.planner.tool_id).to_upper()
	if not session.run.state.hand.tools.is_empty():
		return "TAP A GADGET TO ARM IT"
	if hud.show_power_cells:
		return "POWER CELL: +1 POWER EACH"
	return ""


static func _tool(ci: CanvasItem, session: GameSession, index: int, time: float) -> void:
	var rect := UiMetrics.tool_rect(index)
	var hand := session.run.state.hand.tools
	if index >= hand.size():
		UiKit.well(ci, rect)
		UiKit.text_in(ci, rect, "-", 8, UiKit.DIM)
		return
	var id := hand[index]
	var armed := session.planner.tool_id == id
	var pulse := 0.6 + 0.4 * sin(time * 7.0)
	UiKit.well(ci, rect, UiKit.ACTIVE_FILL if armed else UiKit.BRASS_DARK)
	if armed:
		ci.draw_rect(rect, Color(UiKit.GOLD, pulse), false, 1.0)
	UiKit.bolt(ci, rect.position + Vector2(rect.size.x / 2.0, 11), 6.0, UiKit.GOLD if armed else UiKit.INK)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, rect.size.y - 15), Vector2(rect.size.x, 12)), DisplayNames.tool_initials(id), 8, UiKit.INK)


static func _power_cells(ci: CanvasItem, hud: HudModel, planner: TurnPlanner) -> void:
	for spend in range(1, UiMetrics.MAX_POWER_CELL_BUTTONS + 1):
		UiKit.bolt_button(ci, UiMetrics.power_cell_button_rect(spend), "+%d" % spend, spend <= hud.power_cells, planner.power_cells == spend, 8)
