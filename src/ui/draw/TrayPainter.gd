class_name TrayPainter
extends RefCounted

## The gadget tray (free, single-use, no belt shift) and the battery boost buttons, as
## icons: a bolt per gadget, a bolt and a figure per boost, an arrow for Salvage's mode.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, time: float) -> void:
	var planner := session.planner
	ChromeKit.plate(ci, UiMetrics.TRAY)
	if hud.show_gadgets:
		for i in 3:
			_gadget(ci, session, i, time)
	if hud.show_batteries:
		_batteries(ci, hud, planner)
	if TapRouter.mode_label(session) != "":
		_mode(ci, planner.salvage_drop)


static func _gadget(ci: CanvasItem, session: GameSession, index: int, time: float) -> void:
	var rect := UiMetrics.gadget_rect(index)
	var hand := session.run.state.hand.gadgets
	if index >= hand.size():
		ChromeKit.well(ci, rect)
		return
	var id := hand[index]
	var armed := session.planner.gadget_id == id
	var pulse := 0.6 + 0.4 * sin(time * 7.0)
	ChromeKit.button(ci, rect, true, armed)
	if armed:
		ci.draw_rect(rect, Color(PackPalette.GOLD, pulse), false, 1.0)
	UiKit.bolt(ci, rect.position + Vector2(rect.size.x / 2.0, 11), 6.0, PackPalette.GOLD if armed else PackPalette.FOAM)
	UiKit.text_in(ci, Rect2(rect.position + Vector2(0, rect.size.y - 14), Vector2(rect.size.x, 12)), DisplayNames.gadget_initials(id), 8, PackPalette.WHITE)


static func _batteries(ci: CanvasItem, hud: HudModel, planner: TurnPlanner) -> void:
	for spend in range(1, UiMetrics.MAX_BATTERY_BUTTONS + 1):
		var rect := UiMetrics.battery_button_rect(spend)
		var enabled := spend <= hud.batteries
		var active := planner.batteries == spend
		ChromeKit.button(ci, rect, enabled, active)
		var figure := "+%d" % spend
		var width := UiKit.number_width(figure, 10)
		var left := rect.position.x + (rect.size.x - width - 9.0) / 2.0
		UiKit.number(ci, Vector2(left, rect.position.y + rect.size.y / 2.0 + 3.6), figure, 10, ChromeKit.button_ink(enabled, active))
		UiKit.bolt(ci, Vector2(left + width + 5.0, rect.position.y + rect.size.y / 2.0), 4.0, PackPalette.GOLD if enabled else PackPalette.WATER)


## Salvage's pick-up / drop switch: an arrow up (pick up) or down (drop).
static func _mode(ci: CanvasItem, dropping: bool) -> void:
	var rect := UiMetrics.mode_button_rect()
	ChromeKit.button(ci, rect, true, dropping)
	UiKit.triangle(ci, rect.get_center(), 5.0, dropping, PackPalette.WHITE)
