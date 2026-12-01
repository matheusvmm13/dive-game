class_name PreviewPainter
extends RefCounted

## What separates previewing from committing: a strip under the trench with chips for
## what the previewed turn would do (nothing is drawn while nothing is previewed), and the
## CONFIRM and cancel buttons on the conveyor rail once a turn is ready.

const STRIP_HEIGHT := 16.0
const CHIP_SIZE := 9
const TONES := {
	PreviewSummary.GOOD: PackPalette.FOAM,
	PreviewSummary.WARN: PackPalette.GOLD,
	PreviewSummary.BAD: PackPalette.DANGER,
	PreviewSummary.INFO: PackPalette.SHINE,
}


## The strip under the last trench row: chips (figures with a glyph) for what the previewed
## turn would do, one line of math. Nothing is drawn while nothing is previewed.
static func strip_rect() -> Rect2:
	return Rect2(UiMetrics.TRENCH.position.x, UiMetrics.TRENCH.end.y - STRIP_HEIGHT, UiMetrics.TRENCH.size.x, STRIP_HEIGHT)


static func paint_strip(ci: CanvasItem, session: GameSession) -> void:
	var planner := session.planner
	var report := planner.preview()
	if report == null:
		return
	var strip := strip_rect()
	ci.draw_rect(strip, Color(PackPalette.ABYSS, 0.94))
	ci.draw_rect(Rect2(strip.position, Vector2(strip.size.x, 1)), PackPalette.WATER)
	_chips(ci, strip, PreviewSummary.chips(session.resolver(), report, planner.previewed_action()))


## CONFIRM and cancel, drawn last so nothing covers them.
static func paint_buttons(ci: CanvasItem, session: GameSession, time: float) -> void:
	var planner := session.planner
	if planner.is_confirmable():
		var pulse := 0.75 + 0.25 * sin(time * 6.0)
		var rect := UiMetrics.confirm_rect()
		ChromeKit.button(ci, rect, true, true)
		ci.draw_rect(rect.grow(-1), Color(PackPalette.KELP_LIGHT, pulse * 0.55))
		_check(ci, Vector2(rect.position.x + 11.0, rect.get_center().y))
		UiKit.text_in(ci, Rect2(rect.position + Vector2(16, 0), rect.size - Vector2(16, 0)), "CONFIRM", 8, PackPalette.WHITE)
	if planner.has_selection():
		var cancel := UiMetrics.cancel_rect()
		ChromeKit.button(ci, cancel, true, false)
		ci.draw_rect(cancel.grow(-1), Color(PackPalette.DANGER, 0.45))
		UiKit.cross(ci, cancel.grow(-4), PackPalette.WHITE)


static func _check(ci: CanvasItem, centre: Vector2) -> void:
	ci.draw_polyline(PackedVector2Array([centre + Vector2(-4, 0), centre + Vector2(-1, 3), centre + Vector2(4, -3)]), PackPalette.WHITE, 2.0)


static func _chips(ci: CanvasItem, strip: Rect2, chips: Array[PreviewSummary.Chip]) -> void:
	var total := 0.0
	for chip in chips:
		total += UiKit.number_width(chip.text, CHIP_SIZE) + 10.0
	var x := strip.position.x + (strip.size.x - total + 4.0) / 2.0
	for chip in chips:
		var width := UiKit.number_width(chip.text, CHIP_SIZE) + 6.0
		var rect := Rect2(x, strip.position.y + 2, width, strip.size.y - 4)
		ci.draw_rect(rect, Color(PackPalette.ROCK_DARK, 0.95))
		ci.draw_rect(rect, TONES[chip.tone], false, 1.0)
		UiKit.number_in(ci, rect, chip.text, CHIP_SIZE, TONES[chip.tone].lightened(0.3))
		x += width + 4.0
