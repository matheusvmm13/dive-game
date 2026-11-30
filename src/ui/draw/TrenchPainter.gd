class_name TrenchPainter
extends RefCounted

## The vertical trench: depth-tinted water, tiles with their glyphs, preview
## highlights from TurnPlanner destinations, the submarine and the diver.


static func paint(ci: CanvasItem, session: GameSession, hud: HudModel, first_row: int, diver_row: float, destinations: Array[TurnPlanner.Destination], hint: String, time: float, collapse: Array[CollapseAnimation.Frame] = []) -> void:
	var background := DepthPalette.background(roundi(diver_row))
	ci.draw_rect(UiMetrics.TRENCH, background)
	ci.draw_rect(Rect2(UiMetrics.TRENCH.position, Vector2(UiMetrics.TRENCH.size.x, 60)), Color(1, 1, 1, 0.04))
	_drifting_bubbles(ci, time, background)
	if first_row == 0:
		_submarine(ci, first_row)
	if collapse.is_empty():
		for cell in TrenchLayout.cells(session.resolver()):
			if cell.row >= first_row and cell.row < first_row + UiMetrics.VISIBLE_ROWS:
				var rect := UiMetrics.tile_rect(cell.row, first_row, cell.column)
				_tile(ci, cell, rect, background)
				if not cell.on_route:
					ci.draw_rect(rect.grow(1), Color(background, 0.45))
	else:
		_collapsing(ci, collapse, first_row, background)
	_highlights(ci, destinations, first_row)
	_diver(ci, hud, first_row, diver_row, time)
	if hint != "":
		var strip := Rect2(0, UiMetrics.TRENCH.end.y - 14, 270, 14)
		ci.draw_rect(strip, Color(0.02, 0.04, 0.09, 0.78))
		UiKit.text_in(ci, strip, hint, 9, UiKit.INK)


static func _drifting_bubbles(ci: CanvasItem, time: float, background: Color) -> void:
	for i in 14:
		var x := fposmod(i * 71.3, 270.0)
		var y := fposmod(-time * (6.0 + i % 5 * 3.0) + i * 53.7, UiMetrics.TRENCH.size.y)
		ci.draw_circle(Vector2(x, UiMetrics.TRENCH.position.y + y), 1.0 + i % 3 * 0.5, background.lightened(0.35) * Color(1, 1, 1, 0.35))


static func _submarine(ci: CanvasItem, first_row: int) -> void:
	var rect := UiMetrics.tile_rect(0, first_row)
	var centre := rect.position + rect.size / 2.0
	ci.draw_rect(Rect2(0, rect.position.y - 1, 270, 2), Color(1, 1, 1, 0.5))
	ci.draw_rect(Rect2(centre + Vector2(-26, -5), Vector2(52, 11)), UiKit.GOLD)
	ci.draw_rect(Rect2(centre + Vector2(-8, -10), Vector2(14, 6)), UiKit.GOLD.darkened(0.15))
	for i in 3:
		ci.draw_circle(centre + Vector2(-14 + i * 10, 0), 2.0, Color("#0C4A6E"))
	UiKit.text(ci, centre + Vector2(34, 4), "SUB", 8, UiKit.INK)


static func _tile(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, background: Color) -> void:
	var fill := background.lightened(0.10)
	if cell.is_sand:
		fill = background.darkened(0.12)
	var edge := UiKit.GOLD if cell.is_stack else background.darkened(0.32)
	UiKit.box(ci, rect, fill, edge)
	var centre_y := rect.position.y + rect.size.y / 2.0
	for i in cell.dots:
		ci.draw_circle(Vector2(rect.position.x + 8 + i * 8, centre_y), 3.0, UiKit.DOT_COLOURS[cell.dots])
	if cell.points >= 0:
		UiKit.text(ci, Vector2(rect.position.x + 54, centre_y + 4), "%d pts" % cell.points, 9, UiKit.INK)
	elif cell.dots > 0:
		UiKit.text(ci, Vector2(rect.position.x + 54, centre_y + 4), "?", 10, DepthPalette.accent(cell.depth))
	if cell.is_stack:
		UiKit.text(ci, Vector2(rect.position.x + 96, centre_y + 4), "RUIN STACK x%d" % cell.treasure_count, 8, UiKit.GOLD)
	var feature_x := rect.end.x - 12.0
	for k in cell.current_strength if cell.current_dir != 0 else 0:
		UiKit.triangle(ci, Vector2(feature_x - k * 8.0, centre_y), 3.0, cell.current_dir == Direction.DOWN, DepthPalette.accent(cell.depth))
	if cell.has_vent:
		ci.draw_circle(Vector2(feature_x, centre_y), 4.0, Color("#FB923C"))
		ci.draw_circle(Vector2(feature_x, centre_y), 1.6, Color("#FEF3C7"))
	if cell.has_coral:
		_coral(ci, Vector2(feature_x, centre_y + 5.0))


## The between-dives collapse: sand fades away (drawn over with the water colour),
## deeper tiles slide up.
static func _collapsing(ci: CanvasItem, frames: Array[CollapseAnimation.Frame], first_row: int, background: Color) -> void:
	for frame in frames:
		if frame.alpha <= 0.0:
			continue
		var rect := UiMetrics.tile_rect(frame.row, first_row)
		_tile(ci, TrenchLayout.Cell.new(frame.tile, frame.from_depth), rect, background)
		if frame.alpha < 1.0:
			ci.draw_rect(rect.grow(1), Color(background, 1.0 - frame.alpha))


static func _coral(ci: CanvasItem, base: Vector2) -> void:
	var colour := Color("#F472B6")
	for i in 3:
		var x := base.x - 6.0 + i * 6.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5, base.y), Vector2(x + 2.5, base.y), Vector2(x, base.y - 9.0 + (i % 2) * 3.0)]), colour)


static func _highlights(ci: CanvasItem, destinations: Array[TurnPlanner.Destination], first_row: int) -> void:
	for destination in destinations:
		if destination.row < first_row or destination.row >= first_row + UiMetrics.VISIBLE_ROWS:
			continue
		var rect := UiMetrics.tile_rect(destination.row, first_row, destination.column)
		ci.draw_rect(rect, PreviewHighlights.fill(destination.highlight))
		if destination.smash_only:
			UiKit.text_in(ci, rect, "SMASH", 8, UiKit.INK)
		if destination.highlight == PreviewHighlights.FATAL:
			ci.draw_line(rect.position + Vector2(4, 3), rect.end - Vector2(4, 3), UiKit.INK, 1.5)
			ci.draw_line(Vector2(rect.position.x + 4, rect.end.y - 3), Vector2(rect.end.x - 4, rect.position.y + 3), UiKit.INK, 1.5)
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
	for i in hud.bubbles.size():
		var loot := Vector2(x + 10 + i * 6, y - 8 + sin(time * 2.0 + i) * 2.0)
		ci.draw_line(Vector2(x, y + bob), loot, Color(1, 1, 1, 0.25), 1.0)
		ci.draw_circle(loot, 2.6, UiKit.DOT_COLOURS[hud.bubbles[i].dots])
	ci.draw_rect(Rect2(x - 3, y - 2 + bob, 7, 8), Color("#FDE047"))
	ci.draw_rect(Rect2(x - 2, y + 5 + bob, 2, 3), Color("#CA8A04"))
	ci.draw_rect(Rect2(x + 1, y + 5 + bob, 2, 3), Color("#CA8A04"))
	ci.draw_circle(Vector2(x, y - 5 + bob), 4.0, Color("#E0F2FE"))
	ci.draw_circle(Vector2(x + 1, y - 5 + bob), 2.0, Color("#0369A1"))
