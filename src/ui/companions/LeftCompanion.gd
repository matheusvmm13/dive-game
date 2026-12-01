class_name LeftCompanion
extends CompanionPanel

## Quota & Dive Ledger: the Brass Ledger Gauge and dive bells (the same LedgerModel the
## HUD draws), the level brief as three stamps, and the relics in the pack.

const TUBE_HEIGHT := 13.0
const ROW_HEIGHT := 16.0


func _paint(inner: Rect2) -> void:
	var model := LedgerPanelModel.from(session)
	var width := inner.size.x - 4.0
	var x := inner.position.x + 2.0
	var y := _heading(Vector2(x, inner.position.y + 8.0), "LEDGER", width)
	LedgerPainter.paint_tube(self, Rect2(x, y + 2.0, width, TUBE_HEIGHT), model.ledger, _time)
	y += TUBE_HEIGHT + 14.0
	UiKit.number(self, Vector2(x, y), model.banked_label, 10, UiKit.INK)
	y += 6.0
	UiKit.text(self, Vector2(x, y + 8.0), model.dive_label, 8, UiKit.DIM)
	LedgerPainter.paint_bells(self, model.ledger, x + width - LedgerPainter.BELL_HALF, y + 4.0, _time)
	y += 22.0
	y = _brief(model, x, y, width)
	y = _pack(model, x, y + 6.0, width, inner.end.y)


func _brief(model: LedgerPanelModel, x: float, y: float, width: float) -> float:
	y = _heading(Vector2(x, y + 4.0), "LEVEL BRIEF", width)
	for line in [model.depth_label, model.dive_label, model.quota_label]:
		var rect := Rect2(x, y - 2.0, width, 12.0)
		UiKit.well(self, rect)
		UiKit.text_in(self, rect, line, 8, UiKit.INK)
		y += 15.0
	return y


func _pack(model: LedgerPanelModel, x: float, y: float, width: float, bottom: float) -> float:
	y = _heading(Vector2(x, y + 4.0), "CARRIED", width)
	for row in model.relics:
		if y + ROW_HEIGHT > bottom - 22.0:
			break
		_relic_row(row, Rect2(x, y - 2.0, width, ROW_HEIGHT - 2.0))
		y += ROW_HEIGHT
	if model.more > 0:
		UiKit.text(self, Vector2(x, y + 7.0), "+%d MORE" % model.more, 8, UiKit.DIM)
		y += 12.0
	if model.relics.is_empty():
		UiKit.text(self, Vector2(x, y + 7.0), "NOTHING YET", 8, UiKit.DIM)
		y += 12.0
	var warn := model.ledger.ghost_is_range
	UiKit.paragraph(self, Vector2(x, y + 9.0), model.total_label, 8, UiKit.WARN if warn else UiKit.GOLD, width)
	return y


func _relic_row(row: LedgerPanelModel.Row, rect: Rect2) -> void:
	UiKit.well(self, rect)
	BadgePainter.paint(self, TileBadges.for_dots(row.dots), Vector2(rect.position.x + 9.0, rect.get_center().y), _time)
	var numeral_x := rect.position.x + 18.0
	UiKit.text(self, Vector2(numeral_x, rect.get_center().y + 3.0), row.numeral, 8, UiKit.DOT_COLOURS[row.dots])
	var points_x := numeral_x + UiKit.text_width("III", 8) + 4.0
	UiKit.text(self, Vector2(points_x, rect.get_center().y + 3.0), row.points, 8, UiKit.INK if row.known else UiKit.DIM)
	if row.stacked:
		draw_rect(rect, UiKit.GOLD, false, 1.0)
