class_name O2Gauge
extends Control

## The oxygen meter as one tall glass tube: a bubble glyph, one segment per breath, the
## figure beneath and the next turn's drain as down-chevrons. A previewed spend flashes
## the segments it would burn; the low-air warning pulses the frame (no label).

const CELL_H := 4.0
const CELL_GAP := 1.0
const BAR_W := 22.0
const TOP := 34.0
const FOOT := 44.0

var _hud: HudModel
var _bar: O2BarModel
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(58, 204)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(hud: HudModel, bar: O2BarModel) -> void:
	_hud = hud
	_bar = bar
	set_process(hud.warning != TurnaroundWarning.NONE or bar.current != bar.after)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	ChromeStyle.plate(self, rect)
	if _hud == null:
		return
	var tone := _tone()
	var pulse := 0.5 + 0.5 * sin(_time * 8.0)
	if _hud.warning != TurnaroundWarning.NONE:
		ChromeStyle.rounded(self, rect, Color(0, 0, 0, 0), ChromeStyle.RADIUS, Color(tone, 0.35 + 0.65 * pulse), 2)
	ChromeStyle.bubbles(self, Vector2(size.x * 0.5, 17.0), tone)
	_cells(tone)
	var figure := "%d" % _hud.o2
	if _bar.current != _bar.after:
		figure = "%d" % _bar.after
	UiKit.number_in(self, Rect2(0, size.y - FOOT + 2.0, size.x, 18.0), figure, 16, Color.WHITE if _bar.fatal else UiKit.INK)
	_drain(tone)


func _tone() -> Color:
	if _hud.oxygen_level == OxygenAlert.CRITICAL or _bar.fatal:
		return UiKit.BAD
	if _hud.oxygen_level == OxygenAlert.LOW or _hud.warning != TurnaroundWarning.NONE:
		return UiKit.WARN
	return UiKit.GOOD


func _cells(tone: Color) -> void:
	var cells := maxi(_bar.max_o2, 1)
	var x := (size.x - BAR_W) * 0.5
	var step := (size.y - TOP - FOOT) / cells
	var well := Rect2(x - 3.0, TOP - 3.0, BAR_W + 6.0, size.y - TOP - FOOT + 6.0)
	ChromeStyle.rounded(self, well, ChromeStyle.TRACK, 4, ChromeStyle.EDGE_DIM, 1)
	for i in cells:
		var y := size.y - FOOT - (i + 1) * step
		var cell := Rect2(x, y + CELL_GAP * 0.5, BAR_W, maxf(step - CELL_GAP, 1.0))
		if i < _bar.after:
			draw_rect(cell, tone)
			draw_rect(Rect2(cell.position, Vector2(cell.size.x, 1)), tone.lightened(0.4))
		elif i < _bar.current:
			var flash := 0.45 + 0.4 * (0.5 + 0.5 * sin(_time * 9.0))
			draw_rect(cell, Color(1, 0.3, 0.3, flash + 0.15) if _bar.fatal else Color(1, 1, 1, flash))
		else:
			draw_rect(cell, Color("#16283A"))


func _drain(tone: Color) -> void:
	var colour := UiKit.WARN if _hud.backpack_used > 0 else Color(UiKit.DIM, 0.7)
	var count := clampi(_hud.drain, 1, 4)
	var start := size.x * 0.5 - (count - 1) * 4.5
	for i in count:
		UiKit.chevron(self, Vector2(start + i * 9.0, size.y - 12.0), 3.0, true, colour)
	if tone == UiKit.BAD:
		draw_rect(Rect2(6, size.y - 5, size.x - 12, 1), Color(tone, 0.6))
