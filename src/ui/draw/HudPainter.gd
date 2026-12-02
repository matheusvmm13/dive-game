class_name HudPainter
extends RefCounted

## Top HUD in three rows: depth / dive / archive points; the oxygen gauge drawn as
## one cell per breath (with the preview drain flashing and the air warning pulsing
## the frame); the 3-slot backpack, the next turn's drain, and power_cell tokens.

const FRAME := Rect2(6, 17, 258, 14)
## The Brass Ledger Gauge on the first row: gold banked, ghost carried, pace ticks.
const TUBE := Rect2(58, 2, 154, 13)
const BELLS_RIGHT := 263.0
const BELLS_CENTRE_Y := 9.0


static func paint(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float, ledger: LedgerModel = null) -> void:
	UiKit.plate(ci, UiMetrics.HUD)
	_readouts(ci, hud, ledger, time)
	_oxygen(ci, hud, bar, time)
	_backpack(ci, hud)
	_status(ci, hud, time)
	if hud.show_power_cells:
		_power_cells(ci, hud)


## The first row: the depth in caps and sans, the ledger tube and the dive bells.
static func _readouts(ci: CanvasItem, hud: HudModel, ledger: LedgerModel, time: float) -> void:
	var depth := "%d" % hud.depth
	UiKit.text(ci, Vector2(7, 12), "DEPTH", 8, UiKit.DIM)
	UiKit.number(ci, Vector2(7 + UiKit.text_width("DEPTH", 8) + 4, 12), depth, 11, UiKit.INK)
	if ledger == null:
		return
	LedgerPainter.paint_tube(ci, TUBE, ledger, time)
	LedgerPainter.paint_bells(ci, ledger, BELLS_RIGHT, BELLS_CENTRE_Y, time)


static func _oxygen(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float) -> void:
	UiKit.brass_frame(ci, FRAME)
	var colour := UiKit.GOOD
	match hud.oxygen_level:
		OxygenAlert.LOW:
			colour = UiKit.WARN
		OxygenAlert.CRITICAL:
			colour = UiKit.BAD
	if hud.warning != TurnaroundWarning.NONE and hud.oxygen_level == OxygenAlert.NORMAL:
		colour = UiKit.WARN
	var cells := maxi(bar.max_o2, 1)
	var cell_width := (FRAME.size.x - 6.0) / cells
	for i in cells:
		var rect := Rect2(FRAME.position.x + 3.0 + i * cell_width, FRAME.position.y + 3.0, maxf(cell_width - 1.0, 1.0), FRAME.size.y - 6.0)
		if i < bar.after:
			ci.draw_rect(rect, colour)
			ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), colour.lightened(0.35))
		elif i < bar.current:
			var flash := 0.4 + 0.45 * (0.5 + 0.5 * sin(time * 9.0))
			ci.draw_rect(rect, Color(1, 0.25, 0.25, flash + 0.15) if bar.fatal else Color(1, 1, 1, flash))
		else:
			ci.draw_rect(rect, Color("#14202E"))
	if hud.warning != TurnaroundWarning.NONE:
		var pulse := 0.5 + 0.5 * sin(time * 8.0)
		ci.draw_rect(FRAME.grow(1), Color(UiKit.BAD if hud.warning == TurnaroundWarning.BLACKOUT_RISK else UiKit.WARN, 0.4 + 0.6 * pulse), false, 1.5)
	var figure := "%d/%d" % [hud.o2, hud.max_o2]
	if bar.current != bar.after:
		figure = "%d>%d" % [bar.current, bar.after]
	var tag_width := UiKit.text_width("O2", 8) + 3.0
	var plate := Rect2(FRAME.position.x + 3, FRAME.position.y + 3, tag_width + UiKit.number_width(figure, 9) + 7, FRAME.size.y - 6)
	ci.draw_rect(plate, Color(UiKit.GLASS, 0.85))
	UiKit.text(ci, Vector2(plate.position.x + 2, FRAME.position.y + 10), "O2", 8, UiKit.DIM)
	UiKit.number(ci, Vector2(plate.position.x + 2 + tag_width, FRAME.position.y + 10), figure, 9, UiKit.INK)


static func _backpack(ci: CanvasItem, hud: HudModel) -> void:
	for i in UiMetrics.BACKPACK_BUBBLES:
		var rect := UiMetrics.loot_rect(i)
		UiKit.well(ci, rect)
		if i < hud.bubbles.size():
			var bubble := hud.bubbles[i]
			UiKit.gem(ci, rect.get_center(), 4.5, UiKit.DOT_COLOURS[bubble.dots])
			if bubble.is_stack:
				ci.draw_rect(rect, UiKit.GOLD, false, 1.0)
				UiKit.number(ci, Vector2(rect.position.x + 2, rect.end.y - 1), "x%d" % bubble.count, 9, UiKit.INK)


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
		var colour := UiKit.WARN if carrying else UiKit.DIM
		var figure := "-%d" % hud.drain
		UiKit.number(ci, Vector2(left, y), figure, 10, colour)
		UiKit.text(ci, Vector2(left + UiKit.number_width(figure, 10) + 3, y), "O2/TURN", 8, colour)


static func _power_cells(ci: CanvasItem, hud: HudModel) -> void:
	for i in hud.max_power_cells:
		var rect := Rect2(263.0 - (i + 1) * 11.0, 36.0, 9, 10)
		UiKit.well(ci, rect)
		if i < hud.power_cells:
			ci.draw_rect(Rect2(rect.position + Vector2(1, 1), rect.size - Vector2(2, 2)), UiKit.GOLD)
			UiKit.bolt(ci, rect.get_center(), 3.2, UiKit.BRASS_SHADOW)
