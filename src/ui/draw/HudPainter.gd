class_name HudPainter
extends RefCounted

## Top HUD in three rows: depth / dive / research points; the oxygen gauge drawn as
## one cell per breath (with the preview drain flashing and the air warning pulsing
## the frame); the 3-slot backpack, the next turn's drain, and battery tokens.

const FRAME := Rect2(6, 14, 258, 17)


static func paint(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float) -> void:
	UiKit.bevel(ci, UiMetrics.HUD, UiKit.PANEL, Color(1, 1, 1, 0.06), Color(0, 0, 0, 0.5))
	UiKit.text(ci, Vector2(7, 10), "DEPTH %d" % hud.depth, 8, UiKit.INK)
	UiKit.text(ci, Vector2(0, 10), hud.dive_label(), 8, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.star_label_right(ci, 263.0, 10.0, hud.score_label(), 8, UiKit.GOLD)
	_oxygen(ci, hud, bar, time)
	_backpack(ci, hud)
	_status(ci, hud, time)
	_batteries(ci, hud)


static func _oxygen(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float) -> void:
	UiKit.box(ci, FRAME, Color("#050A14"), UiKit.PANEL_EDGE)
	var colour := UiKit.GOOD
	match hud.oxygen_level:
		OxygenAlert.LOW:
			colour = UiKit.WARN
		OxygenAlert.CRITICAL:
			colour = UiKit.BAD
	if hud.warning != TurnaroundWarning.NONE and hud.oxygen_level == OxygenAlert.NORMAL:
		colour = UiKit.WARN
	var cells := maxi(bar.max_o2, 1)
	var cell_width := (FRAME.size.x - 4.0) / cells
	for i in cells:
		var rect := Rect2(FRAME.position.x + 2.0 + i * cell_width, FRAME.position.y + 3.0, maxf(cell_width - 1.0, 1.0), FRAME.size.y - 6.0)
		if i < bar.after:
			ci.draw_rect(rect, colour)
			ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), colour.lightened(0.35))
		elif i < bar.current:
			var flash := 0.4 + 0.45 * (0.5 + 0.5 * sin(time * 9.0))
			ci.draw_rect(rect, Color(1, 0.25, 0.25, flash + 0.15) if bar.fatal else Color(1, 1, 1, flash))
		else:
			ci.draw_rect(rect, Color("#0F1A2D"))
	if hud.warning != TurnaroundWarning.NONE:
		var pulse := 0.5 + 0.5 * sin(time * 8.0)
		ci.draw_rect(FRAME.grow(1), Color(UiKit.BAD if hud.warning == TurnaroundWarning.BLACKOUT_RISK else UiKit.WARN, 0.4 + 0.6 * pulse), false, 1.5)
	var label := "AIR %d/%d" % [hud.o2, hud.max_o2]
	if bar.current != bar.after:
		label = "AIR %d>%d" % [bar.current, bar.after]
	var plate := Rect2(FRAME.position.x + 3, FRAME.position.y + 3, UiKit.text_width(label, 8) + 5, FRAME.size.y - 6)
	ci.draw_rect(plate, Color(0, 0, 0, 0.6))
	UiKit.text(ci, Vector2(FRAME.position.x + 5, FRAME.position.y + 12), label, 8, UiKit.INK)


static func _backpack(ci: CanvasItem, hud: HudModel) -> void:
	for i in UiMetrics.BACKPACK_BUBBLES:
		var rect := UiMetrics.loot_rect(i)
		UiKit.bevel(ci, rect, Color("#0F1A2D"), Color(1, 1, 1, 0.08), Color(0, 0, 0, 0.5))
		if i < hud.bubbles.size():
			var bubble := hud.bubbles[i]
			UiKit.gem(ci, rect.get_center(), 4.5, UiKit.DOT_COLOURS[bubble.dots])
			if bubble.is_stack:
				ci.draw_rect(rect, UiKit.GOLD, false, 1.0)
				UiKit.text(ci, Vector2(rect.position.x + 2, rect.end.y - 1), "x%d" % bubble.count, 8, UiKit.INK)


static func _status(ci: CanvasItem, hud: HudModel, time: float) -> void:
	var left := UiMetrics.loot_rect(UiMetrics.BACKPACK_BUBBLES - 1).end.x + 6.0
	var width := 262.0 - 4.0 * 11.0 - left
	var y := 42.0
	if hud.warning != TurnaroundWarning.NONE:
		var pulse := 0.6 + 0.4 * sin(time * 8.0)
		var tone := (UiKit.BAD if hud.warning == TurnaroundWarning.BLACKOUT_RISK else UiKit.WARN).lightened(0.25)
		var label := TurnaroundWarning.text(hud.warning)
		ci.draw_rect(Rect2(left - 3, 35, UiKit.text_width(label, 8) + 6, 12), Color(0.25, 0.02, 0.04, 0.8 * pulse) if hud.warning == TurnaroundWarning.BLACKOUT_RISK else Color(0.25, 0.15, 0.0, 0.8 * pulse))
		UiKit.text(ci, Vector2(left, y), label, 8, tone, width, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var carrying := hud.backpack_used > 0
		UiKit.text(ci, Vector2(left, y), hud.drain_label(), 8, UiKit.WARN if carrying else UiKit.DIM)


static func _batteries(ci: CanvasItem, hud: HudModel) -> void:
	for i in hud.max_batteries:
		var rect := Rect2(263.0 - (i + 1) * 11.0, 36.0, 9, 10)
		UiKit.bevel(ci, rect, Color("#0F1A2D"), Color(1, 1, 1, 0.08), Color(0, 0, 0, 0.5))
		if i < hud.batteries:
			ci.draw_rect(Rect2(rect.position + Vector2(1, 1), rect.size - Vector2(2, 2)), UiKit.GOLD)
			UiKit.bolt(ci, rect.get_center(), 3.2, Color("#3B2A00"))
