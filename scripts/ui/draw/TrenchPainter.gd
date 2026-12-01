class_name TrenchPainter
extends RefCounted

## The trench view: atmosphere, tile plates, preview highlights from the planner
## (with the previewed tile ringed), the submarine and the diver.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, first_row: int, diver_row: float, destinations: Array[TurnPlanner.Destination], time: float, collapse: Array[CollapseAnimation.Frame] = []) -> void:
	var background := DepthPalette.background(roundi(diver_row))
	AtmospherePainter.paint(ci, UiMetrics.TRENCH, background, diver_row, time)
	if first_row == 0:
		_submarine(ci, first_row, hud, time)
	if collapse.is_empty():
		for cell in TrenchLayout.cells(session.resolver()):
			if cell.row >= first_row and cell.row < first_row + UiMetrics.VISIBLE_ROWS:
				var rect := UiMetrics.tile_rect(cell.row, first_row, cell.column)
				TilePainter.paint(ci, cell, rect, background, time)
				if not cell.on_route:
					ci.draw_rect(rect.grow(1), Color(background, 0.5))
	else:
		_collapsing(ci, collapse, first_row, background, time)
	_highlights(ci, session.planner, destinations, first_row, time)
	_diver(ci, hud, first_row, diver_row, time)


static func _submarine(ci: CanvasItem, first_row: int, hud: HudModel, time: float) -> void:
	var rect := UiMetrics.tile_rect(0, first_row)
	var centre := rect.position + rect.size / 2.0 + Vector2(0, sin(time * 1.6) * 0.8)
	AtmospherePainter.surface(ci, rect.position.y - 1.0, 270.0, time)
	var hull := Rect2(centre + Vector2(-27, -5), Vector2(54, 12))
	ci.draw_rect(hull, UiKit.GOLD)
	ci.draw_rect(Rect2(hull.position.x, hull.end.y - 3, hull.size.x, 3), UiKit.GOLD.darkened(0.25))
	ci.draw_rect(Rect2(centre + Vector2(-8, -11), Vector2(14, 6)), UiKit.GOLD.darkened(0.12))
	ci.draw_rect(Rect2(centre + Vector2(4, -15), Vector2(2, 5)), UiKit.GOLD.darkened(0.3))
	for i in 3:
		ci.draw_circle(centre + Vector2(-14 + i * 10, 0), 2.2, Color("#0C4A6E"))
		ci.draw_circle(centre + Vector2(-14.5 + i * 10, -0.5), 0.8, Color("#7DD3FC"))
	UiKit.text(ci, centre + Vector2(32, 4), "SUB", 8, UiKit.INK)
	if TurnaroundWarning.pulses_submarine(hud.warning):
		var pulse := 0.5 + 0.5 * sin(time * 8.0)
		ci.draw_rect(UiMetrics.submarine_rect(first_row), Color(UiKit.WARN, 0.4 + 0.6 * pulse), false, 2.0)
		UiKit.chevron(ci, centre + Vector2(0, 14 + pulse * 2.0), 4.0, false, Color(UiKit.WARN, 0.4 + 0.6 * pulse))


## The between-dives collapse: sand fades away (drawn over with the water colour),
## deeper tiles slide up.
static func _collapsing(ci: CanvasItem, frames: Array[CollapseAnimation.Frame], first_row: int, background: Color, time: float) -> void:
	for frame in frames:
		if frame.alpha <= 0.0:
			continue
		var rect := UiMetrics.tile_rect(frame.row, first_row)
		TilePainter.paint(ci, TrenchLayout.Cell.new(frame.tile, frame.from_depth), rect, background, time)
		if frame.alpha < 1.0:
			ci.draw_rect(rect.grow(1), Color(background, 1.0 - frame.alpha))


static func _highlights(ci: CanvasItem, planner: TurnPlanner, destinations: Array[TurnPlanner.Destination], first_row: int, time: float) -> void:
	var pulse := 0.5 + 0.5 * sin(time * 7.0)
	for destination in destinations:
		if destination.row < first_row or destination.row >= first_row + UiMetrics.VISIBLE_ROWS:
			continue
		var rect := UiMetrics.tile_rect(destination.row, first_row, destination.column)
		var focused := planner.is_focus(destination)
		var fill := PreviewHighlights.fill(destination.highlight)
		ci.draw_rect(rect, Color(fill, minf(fill.a + (0.25 if focused else 0.0), 0.9)))
		if destination.smash_only:
			var plate := Rect2(rect.end.x - 40, rect.position.y + 1, 38, rect.size.y - 2)
			ci.draw_rect(plate, Color(0, 0, 0, 0.6))
			UiKit.text_in(ci, plate, "SMASH", 8, UiKit.INK)
		if destination.highlight == PreviewHighlights.FATAL:
			ci.draw_line(rect.position + Vector2(4, 3), rect.end - Vector2(4, 3), UiKit.INK, 1.5)
			ci.draw_line(Vector2(rect.position.x + 4, rect.end.y - 3), Vector2(rect.end.x - 4, rect.position.y + 3), UiKit.INK, 1.5)
		if focused:
			ci.draw_rect(rect.grow(1), Color(1, 1, 1, 0.7 + 0.3 * pulse), false, 2.0)
			UiKit.chevron(ci, Vector2(rect.position.x - 7, rect.get_center().y), 3.0, false, UiKit.INK)
			if destination.report.pushed_by_current != 0:
				_ghost_arrow(ci, rect, UiMetrics.tile_rect(destination.report.after.trench.row_of(destination.report.depth), first_row, destination.column))


## Curved arrow from where the card leaves you to where a current carries you on.
static func _ghost_arrow(ci: CanvasItem, from: Rect2, to: Rect2) -> void:
	var start := from.position + from.size / 2.0 + Vector2(20, 0)
	var finish := to.position + to.size / 2.0 + Vector2(20, 0)
	var control := (start + finish) / 2.0 + Vector2(14, 0)
	var previous := start
	for i in range(1, 9):
		var t := i / 8.0
		var point := start.lerp(control, t).lerp(control.lerp(finish, t), t)
		ci.draw_line(previous, point, Color(0.7, 1, 1, 0.85), 1.2)
		previous = point
	ci.draw_circle(finish, 2.2, Color(0.7, 1, 1, 0.95))


static func _diver(ci: CanvasItem, hud: HudModel, first_row: int, diver_row: float, time: float) -> void:
	var y := UiMetrics.TRENCH.position.y + (diver_row - first_row) * UiMetrics.ROW_HEIGHT + UiMetrics.ROW_HEIGHT / 2.0
	var x := UiMetrics.DIVER_X
	var bob := sin(time * 3.0) * 1.0
	var kick := sin(time * 6.0) * 1.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, y - 5 + bob), Vector2(x + 26, y - 9 + bob), Vector2(x + 26, y + 3 + bob)]), Color(1, 0.95, 0.7, 0.1))
	for i in hud.bubbles.size():
		var loot := Vector2(x + 10 + i * 6, y - 8 + sin(time * 2.0 + i) * 2.0)
		ci.draw_line(Vector2(x, y + bob), loot, Color(1, 1, 1, 0.25), 1.0)
		UiKit.gem(ci, loot, 2.6, UiKit.DOT_COLOURS[hud.bubbles[i].dots])
	ci.draw_rect(Rect2(x - 3, y - 2 + bob, 7, 8), Color("#FDE047"))
	ci.draw_rect(Rect2(x - 5, y - 1 + bob, 2, 6), Color("#475569"))
	ci.draw_rect(Rect2(x - 2, y + 5 + bob + kick * 0.5, 2, 3), Color("#CA8A04"))
	ci.draw_rect(Rect2(x + 1, y + 5 + bob - kick * 0.5, 2, 3), Color("#CA8A04"))
	ci.draw_circle(Vector2(x, y - 5 + bob), 4.0, Color("#E0F2FE"))
	ci.draw_circle(Vector2(x + 1, y - 5 + bob), 2.0, Color("#0369A1"))
