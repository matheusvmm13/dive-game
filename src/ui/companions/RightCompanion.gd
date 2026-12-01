class_name RightCompanion
extends CompanionPanel

## Action & tile legend: slot strength, the flush tabs, every terrain kind with the
## badge the trench draws, and the keyboard shortcuts. Static and diegetic.

const BADGE_COLUMN := 18.0


func _paint(inner: Rect2) -> void:
	var x := inner.position.x + 2.0
	var width := inner.size.x - 4.0
	var y := inner.position.y + 8.0
	for entry in LegendModel.entries():
		if y > inner.end.y - 10.0:
			break
		match entry.kind:
			LegendModel.Kind.HEADING:
				y = _heading(Vector2(x, y + 2.0), entry.title, width) + 2.0
			LegendModel.Kind.KEY:
				y = _key(entry, x, y, width)
			_:
				y = _row(entry, x, y, width)


func _row(entry: LegendModel.Entry, x: float, y: float, width: float) -> float:
	var text_x := x
	if entry.badge != null:
		BadgePainter.paint(self, entry.badge, Vector2(x + 7.0, y + 3.0), _time)
		text_x = x + BADGE_COLUMN
	UiKit.text(self, Vector2(text_x, y + 6.0), entry.title, 8, UiKit.INK)
	var lines := UiKit.wrap_lines(entry.text, 8, width - (text_x - x))
	var line_y := y + 16.0
	for line in lines:
		UiKit.text(self, Vector2(text_x, line_y), line, 8, UiKit.DIM)
		line_y += UiKit.LINE_HEIGHT
	return maxf(line_y, y + 16.0) + 2.0


func _key(entry: LegendModel.Entry, x: float, y: float, width: float) -> float:
	var cap_width := UiKit.text_width(entry.title, 8) + 8.0
	var cap := Rect2(x, y, cap_width, 12.0)
	UiKit.bevel(self, cap, UiKit.BRASS_DARK)
	draw_rect(cap, UiKit.BRASS_SHADOW, false, 1.0)
	UiKit.text_in(self, cap, entry.title, 8, UiKit.GOLD)
	UiKit.text(self, Vector2(x + cap_width + 4.0, y + 9.0), entry.text, 8, UiKit.INK, maxf(width - cap_width - 4.0, 1.0))
	return y + 16.0
