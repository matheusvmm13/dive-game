class_name TrenchPainter
extends RefCounted

## The trench view: atmosphere, tile plates, preview highlights from the planner
## (with the previewed tile ringed), the submarine and the diver.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, first_row: int, diver_row: float, destinations: Array[TurnPlanner.Destination], time: float, collapse: Array[CollapseAnimation.Frame] = [], pose: String = DiverPose.SWIM) -> void:
	var background := DepthPalette.background(roundi(diver_row))
	var floor_y := UiMetrics.TRENCH.position.y + (TrenchLayout.total_rows(session.resolver()) - first_row) * UiMetrics.ROW_HEIGHT
	AtmospherePainter.paint(ci, UiMetrics.STAGE, background, diver_row, time, floor_y)
	if first_row == 0:
		_submarine(ci, first_row, hud, time)
	if collapse.is_empty():
		var cells := TrenchLayout.cells(session.resolver())
		_pillars(ci, cells, first_row)
		for cell in cells:
			if cell.row >= first_row and cell.row < first_row + UiMetrics.VISIBLE_ROWS:
				var rect := UiMetrics.tile_rect(cell.row, first_row, cell.column)
				TilePainter.paint(ci, cell, rect, background, time)
				if not cell.on_route:
					ci.draw_rect(rect.grow(1), Color(background, 0.5))
	else:
		_collapsing(ci, collapse, first_row, background, time)
	AtmospherePainter.spotlight(ci, UiMetrics.STAGE, _diver_centre(first_row, diver_row), diver_row)
	_highlights(ci, session.planner, destinations, first_row, time)
	_diver(ci, hud, first_row, diver_row, time, pose)


static func _submarine(ci: CanvasItem, first_row: int, hud: HudModel, time: float) -> void:
	var rect := UiMetrics.tile_rect(0, first_row)
	var centre := rect.position + rect.size / 2.0 + Vector2(0, sin(time * 1.6) * 0.8)
	AtmospherePainter.surface(ci, rect.position.y - 1.0, 270.0, time)
	PixelAtlas.draw_sub(ci, centre + Vector2(0, -2))
	if TurnaroundWarning.pulses_submarine(hud.warning):
		var pulse := 0.5 + 0.5 * sin(time * 8.0)
		ci.draw_rect(UiMetrics.submarine_rect(first_row), Color(UiKit.WARN, 0.4 + 0.6 * pulse), false, 2.0)
		UiKit.chevron(ci, centre + Vector2(0, 14 + pulse * 2.0), 4.0, false, Color(UiKit.WARN, 0.4 + 0.6 * pulse))


## A stone pillar between the two lanes of every fork row, one 16x16 cell wide.
static func _pillars(ci: CanvasItem, cells: Array[TrenchLayout.Cell], first_row: int) -> void:
	var rows := {}
	for cell in cells:
		if cell.column != TrenchLayout.CENTRE and cell.row >= first_row and cell.row < first_row + UiMetrics.VISIBLE_ROWS:
			rows[cell.row] = true
	for row in rows:
		var left := UiMetrics.tile_rect(row, first_row, TrenchLayout.LEFT)
		var right := UiMetrics.tile_rect(row, first_row, TrenchLayout.RIGHT)
		var pillar := Rect2(left.end.x, left.position.y, right.position.x - left.end.x, left.size.y)
		ci.draw_rect(pillar, PackPalette.ROCK)
		TilePainter._grain(ci, pillar, "tiles", 2, 2, 0.6)
		ci.draw_rect(pillar, PackPalette.ROCK_DARK, false, 1.0)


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


static func _diver(ci: CanvasItem, hud: HudModel, first_row: int, diver_row: float, time: float, pose: String) -> void:
	var y := UiMetrics.TRENCH.position.y + (diver_row - first_row) * UiMetrics.ROW_HEIGHT + UiMetrics.ROW_HEIGHT / 2.0
	var x := UiMetrics.DIVER_X
	var bob := sin(time * 3.0) * 1.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, y - 5 + bob), Vector2(x + 26, y - 9 + bob), Vector2(x + 26, y + 3 + bob)]), Color(1, 0.95, 0.7, 0.1))
	for i in hud.bubbles.size():
		var loot := Vector2(x + 10 + i * 6, y - 8 + sin(time * 2.0 + i) * 2.0)
		ci.draw_line(Vector2(x, y + bob), loot, Color(1, 1, 1, 0.25), 1.0)
		UiKit.gem(ci, loot, 2.6, UiKit.DOT_COLOURS[hud.bubbles[i].dots])
	PackArt.draw_diver(ci, Vector2(x + 4.0, y + bob), pose, time)


static func _diver_centre(first_row: int, diver_row: float) -> Vector2:
	return Vector2(UiMetrics.DIVER_X, UiMetrics.TRENCH.position.y + (diver_row - first_row) * UiMetrics.ROW_HEIGHT + UiMetrics.ROW_HEIGHT / 2.0)
