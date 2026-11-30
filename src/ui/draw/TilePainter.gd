class_name TilePainter
extends RefCounted

## One trench tile as a small pixel-art plate: sand dunes, hidden relics as gems,
## coral branches, a venting rock, flowing current chevrons or a Ruin Stack chest,
## each with a short caption so no tile has to be guessed.

const SAND := Color("#C9A66B")
const SLATE := Color("#56688A")
const CORAL_PLATE := Color("#7A3A57")
const VENT_PLATE := Color("#3A2A2E")
const STACK_PLATE := Color("#4A3B14")


static func paint(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, background: Color, time: float) -> void:
	var narrow := rect.size.x < 120.0
	var centre_y := rect.position.y + rect.size.y / 2.0
	var plate := _plate_colour(cell, background)
	UiKit.bevel(ci, rect, plate)
	if cell.is_stack:
		ci.draw_rect(rect, UiKit.GOLD, false, 1.0)
	var caption_x := rect.position.x + 19.0
	if cell.dots > 0 and not cell.is_stack:
		_relic_pips(ci, cell, rect, centre_y)
		caption_x = rect.position.x + 6.0 + cell.dots * 8.0 + 4.0
	elif cell.is_stack:
		_chest(ci, Vector2(rect.position.x + 9, centre_y))
	elif cell.has_coral:
		_coral(ci, Vector2(rect.position.x + 9, rect.end.y - 2))
	elif cell.has_vent:
		_vent(ci, Vector2(rect.position.x + 9, rect.end.y - 2), time)
	elif cell.current_dir != 0:
		_current(ci, cell, rect, centre_y, time)
	else:
		_sand_speckle(ci, rect, cell.depth)
		caption_x = rect.position.x + 6.0
	var caption := TileLabels.for_cell(cell, narrow)
	if caption != "":
		var colour := UiKit.INK if (cell.points >= 0 or cell.is_stack) else Color(1, 1, 1, 0.72)
		UiKit.text(ci, Vector2(caption_x, centre_y + 3.0), caption, 8, colour)


static func _plate_colour(cell: TrenchLayout.Cell, background: Color) -> Color:
	if cell.is_stack:
		return STACK_PLATE
	if cell.has_coral:
		return CORAL_PLATE.lerp(background, 0.25)
	if cell.has_vent:
		return VENT_PLATE.lerp(background, 0.2)
	if cell.current_dir != 0:
		return background.lightened(0.1)
	if cell.dots > 0:
		return SLATE.lerp(background, 0.35)
	return SAND.lerp(background, 0.22).darkened(clampf(cell.depth * 0.025, 0.0, 0.3))


static func _relic_pips(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, centre_y: float) -> void:
	for i in cell.dots:
		UiKit.gem(ci, Vector2(rect.position.x + 8.0 + i * 8.0, centre_y), 3.5, UiKit.DOT_COLOURS[cell.dots])


static func _sand_speckle(ci: CanvasItem, rect: Rect2, depth: int) -> void:
	for i in 7:
		var x := rect.position.x + 4.0 + UiKit.noise(depth * 11 + i) * (rect.size.x - 8.0)
		var y := rect.position.y + 3.0 + UiKit.noise(depth * 17 + i + 3) * (rect.size.y - 6.0)
		ci.draw_rect(Rect2(x, y, 1, 1), Color(0, 0, 0, 0.18) if i % 2 == 0 else Color(1, 1, 1, 0.16))


static func _coral(ci: CanvasItem, base: Vector2) -> void:
	var colour := Color("#F472B6")
	for i in 3:
		var x := base.x - 5.0 + i * 5.0
		var top := base.y - 8.0 + (i % 2) * 3.0
		ci.draw_line(Vector2(x, base.y), Vector2(x, top), colour, 2.0)
		ci.draw_rect(Rect2(x - 1, top - 1, 3, 2), Color("#FDA4AF"))


static func _vent(ci: CanvasItem, base: Vector2, time: float) -> void:
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(5, 0), base + Vector2(2, -6), base + Vector2(-2, -6)]), Color("#6B4A3A"))
	ci.draw_rect(Rect2(base.x - 2, base.y - 7, 4, 2), Color("#FB923C"))
	for i in 3:
		var t := fposmod(time * 0.9 + i * 0.33, 1.0)
		ci.draw_circle(base + Vector2(sin(t * 6.0 + i) * 2.0, -8.0 - t * 12.0), 1.5 - t, Color(1, 0.85, 0.6, 1.0 - t))


static func _current(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, centre_y: float, time: float) -> void:
	var down := cell.current_dir == Direction.DOWN
	var accent := DepthPalette.accent(cell.depth)
	var flow := fposmod(time * 1.4, 1.0)
	var count := 3 + cell.current_strength
	for i in count:
		var x := rect.end.x - 10.0 - i * 9.0
		var alpha := 0.35 + 0.65 * (1.0 - absf(fposmod(i * 0.25 + flow, 1.0) - 0.5) * 2.0)
		UiKit.chevron(ci, Vector2(x, centre_y), 3.0, down, Color(accent, alpha))


static func _chest(ci: CanvasItem, centre: Vector2) -> void:
	ci.draw_rect(Rect2(centre.x - 6, centre.y - 3, 12, 8), Color("#B45309"))
	ci.draw_rect(Rect2(centre.x - 6, centre.y - 5, 12, 3), UiKit.GOLD)
	ci.draw_rect(Rect2(centre.x - 1, centre.y - 1, 2, 3), Color("#1F1300"))
