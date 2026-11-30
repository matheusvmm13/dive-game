class_name PreviewPainter
extends RefCounted

## What separates previewing from committing: a strip under the trench with chips for
## what the previewed turn would do (or the hint when nothing is previewed), and the
## CONFIRM and cancel buttons on the conveyor rail once a turn is ready.

const STRIP_HEIGHT := 14.0
const TONES := {
	PreviewSummary.GOOD: Color("#2DD4BF"),
	PreviewSummary.WARN: Color("#FBBF24"),
	PreviewSummary.BAD: Color("#F05252"),
	PreviewSummary.INFO: Color("#7FA8D8"),
}


## The chips (or hint) strip, drawn over the bottom of the trench.
static func paint_strip(ci: CanvasItem, session: GameSession) -> void:
	var planner := session.planner
	var strip := Rect2(0, UiMetrics.TRENCH.end.y - STRIP_HEIGHT, 270, STRIP_HEIGHT)
	ci.draw_rect(strip, Color(0.02, 0.04, 0.09, 0.82))
	var report := planner.preview()
	if report != null:
		_chips(ci, strip, PreviewSummary.chips(session.resolver(), report, planner.previewed_action()))
	else:
		UiKit.text_in(ci, strip, HintText.for_session(session).to_upper(), 8, UiKit.INK)


## CONFIRM and cancel, drawn last so nothing covers them.
static func paint_buttons(ci: CanvasItem, session: GameSession, time: float) -> void:
	var planner := session.planner
	if planner.is_confirmable():
		var pulse := 0.75 + 0.25 * sin(time * 6.0)
		var rect := UiMetrics.confirm_rect()
		UiKit.bevel(ci, rect, Color(0.18, 0.83, 0.75, pulse), Color(1, 1, 1, 0.5), Color(0, 0, 0, 0.35))
		UiKit.text_in(ci, rect, "CONFIRM", 8, Color("#042F2E"))
	if planner.has_selection():
		var cancel := UiMetrics.cancel_rect()
		UiKit.bevel(ci, cancel, Color("#7F1D1D"), Color(1, 1, 1, 0.3), Color(0, 0, 0, 0.4))
		UiKit.cross(ci, cancel, UiKit.INK)


static func _chips(ci: CanvasItem, strip: Rect2, chips: Array[PreviewSummary.Chip]) -> void:
	var total := 0.0
	for chip in chips:
		total += UiKit.text_width(chip.text, 8) + 10.0
	var x := strip.position.x + (strip.size.x - total + 4.0) / 2.0
	for chip in chips:
		var width := UiKit.text_width(chip.text, 8) + 6.0
		var rect := Rect2(x, strip.position.y + 2, width, strip.size.y - 4)
		ci.draw_rect(rect, Color(TONES[chip.tone], 0.22))
		ci.draw_rect(rect, TONES[chip.tone], false, 1.0)
		UiKit.text_in(ci, rect, chip.text, 8, TONES[chip.tone].lightened(0.35))
		x += width + 4.0
