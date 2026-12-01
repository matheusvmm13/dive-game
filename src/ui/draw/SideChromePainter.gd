class_name SideChromePainter
extends RefCounted

## The Downwell-style meters down both edges of the play column, in place of a top HUD:
## on the left the dive `X/Y`, a tall oxygen bar (one cell per breath, the previewed
## drain flashing, the air warning pulsing its frame), the oxygen and next-drain figures
## and the three backpack slots; on the right the Brass Ledger as a tall gold-and-ghost
## tube with its figures. Figures and glyphs only: no words.

const CELL_FLASH_RATE := 9.0


static func paint(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float, ledger: LedgerModel) -> void:
	var model := SideChromeModel.from(hud, bar, ledger)
	_left(ci, hud, model, time)
	_right(ci, model, ledger, time)


static func _left(ci: CanvasItem, hud: HudModel, model: SideChromeModel, time: float) -> void:
	ChromeKit.rail(ci, UiMetrics.LEFT_RAIL, true)
	UiKit.number_in(ci, UiMetrics.dive_rect(), model.dive_text, 9, PackPalette.FOAM)
	_oxygen(ci, hud, model, time)
	UiKit.number_in(ci, UiMetrics.o2_figure_rect(), model.o2_text, 10, oxygen_colour(hud).lightened(0.25))
	var carrying := hud.backpack_used > 0
	UiKit.number_in(ci, UiMetrics.drain_rect(), model.drain_text, 9, PackPalette.GOLD if carrying else PackPalette.SHINE.darkened(0.15))
	_backpack(ci, hud)


## The oxygen bar's tone: cyan, then amber when low, red when critical; amber too while
## the turn-around warning is up.
static func oxygen_colour(hud: HudModel) -> Color:
	match hud.oxygen_level:
		OxygenAlert.LOW:
			return PackPalette.GOLD
		OxygenAlert.CRITICAL:
			return PackPalette.DANGER
	if hud.warning != TurnaroundWarning.NONE:
		return PackPalette.GOLD
	return PackPalette.ACCENT


## Cell rectangles from the foot of the tube upward; whole pixels so they stay crisp.
static func o2_cell_rects(inner: Rect2, cells: int) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var count := maxi(cells, 1)
	var pitch := maxf(floorf(inner.size.y / count), 2.0)
	for i in count:
		rects.append(Rect2(inner.position.x + 1.0, inner.end.y - (i + 1) * pitch, inner.size.x - 2.0, pitch - 1.0))
	return rects


static func _oxygen(ci: CanvasItem, hud: HudModel, model: SideChromeModel, time: float) -> void:
	var inner := ChromeKit.tube(ci, UiMetrics.o2_bar_rect())
	var colour := oxygen_colour(hud)
	var rects := o2_cell_rects(inner, model.o2_cells)
	for i in rects.size():
		var rect := rects[i]
		if i < model.o2_filled:
			ci.draw_rect(rect, colour)
			ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), colour.lightened(0.4))
		elif i < model.o2_filled + model.o2_preview_cells:
			var flash := 0.4 + 0.45 * (0.5 + 0.5 * sin(time * CELL_FLASH_RATE))
			ci.draw_rect(rect, Color(PackPalette.DANGER, flash + 0.15) if model.o2_fatal else Color(1, 1, 1, flash))
	if hud.warning != TurnaroundWarning.NONE:
		var pulse := 0.5 + 0.5 * sin(time * 8.0)
		var tone := PackPalette.DANGER if hud.warning == TurnaroundWarning.BLACKOUT_RISK else PackPalette.GOLD
		ci.draw_rect(UiMetrics.o2_bar_rect().grow(1), Color(tone, 0.4 + 0.6 * pulse), false, 1.5)


static func _backpack(ci: CanvasItem, hud: HudModel) -> void:
	for i in UiMetrics.BACKPACK_BUBBLES:
		var rect := UiMetrics.loot_rect(i)
		ChromeKit.well(ci, rect)
		if i < hud.bubbles.size():
			var bubble := hud.bubbles[i]
			UiKit.gem(ci, rect.get_center() + Vector2(0, -2), 5.5, PackPalette.GOLD)
			for dot in bubble.dots:
				ci.draw_rect(Rect2(rect.position.x + 3.0 + dot * 4.0, rect.end.y - 5.0, 2, 2), PackPalette.WHITE)
			if bubble.is_stack:
				ci.draw_rect(rect, PackPalette.GOLD, false, 1.0)
				UiKit.number_outlined(ci, Vector2(rect.end.x - 8.0, rect.end.y - 3.0), "%d" % bubble.count, 8, PackPalette.WHITE, PackPalette.ABYSS)


static func _right(ci: CanvasItem, model: SideChromeModel, ledger: LedgerModel, time: float) -> void:
	ChromeKit.rail(ci, UiMetrics.RIGHT_RAIL, false)
	var figures := UiMetrics.ledger_figure_rect()
	var top := Rect2(figures.position, Vector2(figures.size.x, 11))
	var bottom := Rect2(figures.position + Vector2(0, 11), Vector2(figures.size.x, 11))
	UiKit.number_in(ci, top, model.ledger_current, 9, PackPalette.GOLD)
	ci.draw_rect(Rect2(figures.position.x + 4, figures.position.y + 11, figures.size.x - 8, 1), PackPalette.WATER)
	UiKit.number_in(ci, bottom, model.ledger_target, 9, PackPalette.WHITE)
	LedgerPainter.paint_column(ci, UiMetrics.ledger_column_rect(), ledger, time)
