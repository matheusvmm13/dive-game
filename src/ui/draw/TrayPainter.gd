class_name TrayPainter
extends RefCounted

## Gadget and battery tray plus the floating CONFIRM banner.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, time: float) -> void:
	var planner := session.planner
	UiKit.box(ci, UiMetrics.TRAY, UiKit.PANEL)
	for i in 3:
		_gadget(ci, session, i)
	_batteries(ci, hud, planner)
	var label := TapRouter.mode_label(session)
	if label != "":
		UiKit.button(ci, UiMetrics.mode_button_rect(), label, true, false, 9)
	if planner.is_confirmable():
		var pulse := 0.75 + 0.25 * sin(time * 6.0)
		var rect := UiMetrics.confirm_rect()
		UiKit.box(ci, rect, Color(0.18, 0.83, 0.75, pulse), UiKit.INK)
		UiKit.text_in(ci, rect, "CONFIRM", 11, Color("#042F2E"))


static func _gadget(ci: CanvasItem, session: GameSession, index: int) -> void:
	var rect := UiMetrics.gadget_rect(index)
	var hand := session.run.state.hand.gadgets
	if index >= hand.size():
		UiKit.box(ci, rect, Color(0, 0, 0, 0), UiKit.PANEL_EDGE)
		return
	var id := hand[index]
	var armed := session.planner.gadget_id == id
	UiKit.box(ci, rect, Color("#1E3A5F") if not armed else Color("#2563EB"), UiKit.GOLD if armed else UiKit.GOOD)
	var initials := ""
	for word in DisplayNames.gadget(id).split(" "):
		initials += word[0]
	UiKit.text_in(ci, Rect2(rect.position, Vector2(rect.size.x, rect.size.y - 12)), initials.substr(0, 3), 10, UiKit.INK)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, rect.size.y - 14), Vector2(rect.size.x, 12)), "G%d" % (index + 1), 7, UiKit.DIM)


static func _batteries(ci: CanvasItem, hud: HudModel, planner: TurnPlanner) -> void:
	for i in ConveyorState.MAX_BATTERIES:
		var centre := Vector2(114 + i * 10, UiMetrics.TRAY.position.y + 14)
		var filled := i < hud.batteries
		var spending := filled and i >= hud.batteries - planner.batteries
		ci.draw_circle(centre, 3.6, UiKit.GOLD if filled else UiKit.PANEL_EDGE)
		if spending:
			ci.draw_circle(centre, 1.6, UiKit.BAD)
	if planner.has_selection():
		var strength := planner.slot + planner.batteries
		UiKit.text(ci, Vector2(112, UiMetrics.TRAY.position.y + 36), "S=%d" % strength, 11, UiKit.INK)
	for spend in [1, 2]:
		UiKit.button(ci, UiMetrics.battery_button_rect(spend), "+%d⚡" % spend, true, planner.batteries == spend, 9)
