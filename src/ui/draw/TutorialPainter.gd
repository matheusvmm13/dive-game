class_name TutorialPainter
extends RefCounted

## The tutorial overlay: a dimmed screen with a hole around what to look at (or a
## pulsing outline for lessons that only teach) and the prompt panel.

const DIM := Color(0.0, 0.0, 0.03, 0.62)
const CANVAS := Rect2(0, 0, 270, 480)


static func paint(ci: CanvasItem, coach: TutorialCoach, first_row: int, time: float) -> void:
	var prompt := coach.prompt()
	if prompt == null:
		return
	var pulse := 0.55 + 0.45 * sin(time * 6.0)
	var holes := _holes(prompt, first_row)
	if prompt.dim:
		for rect in SpotlightMask.dim_rects(CANVAS, holes):
			ci.draw_rect(rect, DIM)
	for hole in holes:
		ci.draw_rect(hole, Color(PackPalette.GOLD, pulse), false, 2.0)
	for slot in prompt.pulse_slots:
		ci.draw_rect(UiMetrics.spotlight_slot_rect(slot), Color(PackPalette.GOLD, pulse), false, 2.0)
	if prompt.submarine:
		ci.draw_rect(UiMetrics.submarine_rect(first_row), Color(PackPalette.FOAM, pulse), false, 2.0)
	if prompt.fork_rows.y > 0:
		var fork := UiMetrics.fork_rect(prompt.fork_rows.x, prompt.fork_rows.y, first_row)
		ci.draw_rect(fork, Color(PackPalette.GOLD, pulse), false, 2.0)
		var inner := Color(PackPalette.FOAM, 0.25 * pulse)
		ci.draw_rect(UiMetrics.fork_rect(prompt.fork_rows.x, prompt.fork_rows.y, first_row).grow(-2), inner)
	if prompt.trench:
		ci.draw_rect(UiMetrics.TRENCH.grow(-1), Color(PackPalette.FOAM, pulse * 0.6), false, 2.0)
	_panel(ci, prompt)


static func _holes(prompt: TutorialCoach.Prompt, first_row: int) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	if prompt.tile_row > 0:
		holes.append(UiMetrics.tile_rect(prompt.tile_row, first_row).grow(3))
	if prompt.tray:
		holes.append(UiMetrics.gadget_tray_rect())
	if prompt.slot > 0:
		holes.append(UiMetrics.spotlight_slot_rect(prompt.slot))
	if prompt.o2:
		holes.append(UiMetrics.o2_bar_rect().grow(3))
	return holes


static func _panel(ci: CanvasItem, prompt: TutorialCoach.Prompt) -> void:
	ChromeKit.panel(ci, UiMetrics.PROMPT, PackPalette.GOLD)
	var pad := Vector2(7, 14)
	UiKit.paragraph(ci, UiMetrics.PROMPT.position + pad, prompt.text, 9, PackPalette.WHITE, UiMetrics.PROMPT.size.x - 14.0)
	UiKit.text(ci, UiMetrics.PROMPT.position + Vector2(7, UiMetrics.PROMPT.size.y - 4), "tap to continue", 7, PackPalette.FOAM)
	ChromeKit.button(ci, UiMetrics.PROMPT_SKIP, true, false)
	UiKit.text_in(ci, UiMetrics.PROMPT_SKIP, "SKIP", 7, PackPalette.WHITE)
