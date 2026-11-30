class_name HudPainter
extends RefCounted

## Top HUD: depth, dive, score, the split oxygen gauge and carried loot.


static func paint(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float) -> void:
	UiKit.box(ci, UiMetrics.HUD, UiKit.PANEL)
	UiKit.text(ci, Vector2(8, 15), hud.depth_label(), 11, UiKit.INK)
	UiKit.text(ci, Vector2(0, 15), hud.dive_label(), 11, UiKit.DIM, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.text(ci, Vector2(0, 15), hud.score_label(), 11, UiKit.GOLD, 262.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_oxygen_bar(ci, hud, bar, time)
	for i in hud.carried_tiers.size():
		var rect := UiMetrics.loot_rect(i)
		UiKit.disc(ci, rect.position + Vector2(7, 5), 4.0, UiKit.TIER_COLOURS[hud.carried_tiers[i]])
	if hud.carried_tiers.is_empty():
		UiKit.text(ci, Vector2(8, 45), "no loot", 8, UiKit.DIM)


static func _oxygen_bar(ci: CanvasItem, hud: HudModel, bar: O2BarModel, time: float) -> void:
	var frame := Rect2(8, 20, 254, 14)
	UiKit.box(ci, frame, Color("#050A14"), UiKit.PANEL_EDGE)
	var colour := UiKit.GOOD
	match hud.oxygen_level:
		OxygenAlert.LOW:
			colour = UiKit.WARN
		OxygenAlert.CRITICAL:
			colour = UiKit.BAD
	var unit := (frame.size.x - 2.0) / maxf(1.0, bar.max_o2)
	var solid_width := bar.after * unit
	ci.draw_rect(Rect2(frame.position + Vector2(1, 1), Vector2(solid_width, frame.size.y - 2)), colour)
	if bar.current > bar.after:
		var flash := 0.45 + 0.4 * (0.5 + 0.5 * sin(time * 9.0))
		var segment := Rect2(frame.position + Vector2(1 + solid_width, 1), Vector2((bar.current - bar.after) * unit, frame.size.y - 2))
		ci.draw_rect(segment, Color(1, 1, 1, flash) if not bar.fatal else Color(1, 0.2, 0.2, flash + 0.2))
	if bar.fatal:
		ci.draw_rect(frame.grow(1), UiKit.BAD, false, 1.5)
	var label := hud.o2_label()
	if bar.current != bar.after:
		label = "%d → %d O2" % [bar.current, bar.after]
	UiKit.text_in(ci, frame, label, 9, UiKit.INK)
