class_name LedgerPainter
extends RefCounted

## Draws the Brass Ledger Gauge from a LedgerModel: a brass-and-glass tube with solid
## gold for what is banked, a hatched ghost for what the pack (or the press's pending
## Banks) could add, a "?" over the uncertain stretch, brass pace ticks, the figures in
## the glass, an amber pulse over the empty stretch on the last dive, and the QUOTA MET
## stamp. Dive bells show the dives. One painter serves the dive HUD, the press, the
## blackout continue screen and the result screen.

const OUTLINE := UiKit.GLASS
const BELL_HALF := 5.0
const BELL_PITCH := 11.0
const HATCH_SPACING := 4.0


static func paint_tube(ci: CanvasItem, rect: Rect2, model: LedgerModel, time: float) -> void:
	var inner := UiKit.tube_frame(ci, rect)
	var gold_x := x_for(inner, model.gold_points(), model.quota)
	var certain_x := maxf(x_for(inner, model.banked + model.ghost_min, model.quota), gold_x)
	var possible_x := maxf(x_for(inner, model.banked + model.ghost_max, model.quota), certain_x)
	_ghost(ci, inner, gold_x, certain_x, possible_x, model)
	if gold_x > inner.position.x:
		var gold := Rect2(inner.position, Vector2(gold_x - inner.position.x, inner.size.y))
		ci.draw_rect(gold, UiKit.GOLD)
		ci.draw_rect(Rect2(gold.position, Vector2(gold.size.x, 1)), UiKit.GOLD.lightened(0.45))
	if model.last_dive_warning:
		var pulse := 0.5 + 0.5 * sin(time * 6.0)
		var stretch_x := certain_x
		ci.draw_rect(Rect2(stretch_x, inner.position.y, inner.end.x - stretch_x, inner.size.y), Color(UiKit.WARN.lerp(UiKit.BAD, pulse), 0.22 + 0.38 * pulse))
	for x in tick_positions(inner, model.pace_ticks, model.quota):
		ci.draw_rect(Rect2(x - 0.5, inner.position.y, 1, inner.size.y), Color(UiKit.BRASS_LIGHT, 0.95))
		ci.draw_rect(Rect2(x - 1.5, rect.position.y, 3, 2), UiKit.BRASS_LIGHT)
	_figures(ci, inner, model)
	if model.snap_flash > 0.0:
		ci.draw_rect(inner, Color(1, 1, 1, model.snap_flash))
	var stamp := model.stamp_alpha()
	if stamp > 0.0:
		_stamp(ci, inner, stamp)


## One bell per dive, the last one's centre `BELL_HALF` in from `right_x`.
static func paint_bells(ci: CanvasItem, model: LedgerModel, right_x: float, centre_y: float, time: float) -> void:
	var xs := bell_positions(right_x, model.pips.size())
	for i in model.pips.size():
		_bell(ci, Vector2(xs[i], centre_y), model.pips[i], time)


## The tall ledger column on the right rail: gold from the foot up, the hatched ghost above
## it, pace ticks, a "?" over the uncertain stretch, an amber pulse over the empty stretch on
## the last dive and a gold flash on the Confirm slam. The figures are drawn by the rail.
static func paint_column(ci: CanvasItem, rect: Rect2, model: LedgerModel, time: float) -> void:
	var inner := ChromeKit.tube(ci, rect)
	var gold_y := y_for(inner, model.gold_points(), model.quota)
	var certain_y := minf(y_for(inner, model.banked + model.ghost_min, model.quota), gold_y)
	var possible_y := minf(y_for(inner, model.banked + model.ghost_max, model.quota), certain_y)
	var ghost := PackPalette.GOLD
	if certain_y < gold_y:
		ci.draw_rect(Rect2(inner.position.x, certain_y, inner.size.x, gold_y - certain_y), Color(ghost, 0.2))
		for line in column_hatch_lines(inner, certain_y, gold_y, HATCH_SPACING):
			ci.draw_line(line[0], line[1], Color(ghost, 0.85), 1.0)
	if possible_y < certain_y and model.ghost_is_range:
		ci.draw_rect(Rect2(inner.position.x, possible_y, inner.size.x, certain_y - possible_y), Color(ghost, 0.08))
		for line in column_hatch_lines(inner, possible_y, certain_y, HATCH_SPACING * 2.0):
			ci.draw_line(line[0], line[1], Color(ghost, 0.45), 1.0)
		var mark_y := (possible_y + certain_y) / 2.0 if certain_y - possible_y >= 12.0 else possible_y - 2.0
		UiKit.number_outlined(ci, Vector2(inner.get_center().x - UiKit.number_width("?", 10) / 2.0, mark_y + 4.0), "?", 10, PackPalette.WHITE, PackPalette.ABYSS)
	if gold_y < inner.end.y:
		var gold := Rect2(inner.position.x, gold_y, inner.size.x, inner.end.y - gold_y)
		ci.draw_rect(gold, ghost)
		ci.draw_rect(Rect2(gold.position, Vector2(gold.size.x, 1)), PackPalette.WHITE)
	if model.last_dive_warning:
		var pulse := 0.5 + 0.5 * sin(time * 6.0)
		ci.draw_rect(Rect2(inner.position.x, inner.position.y, inner.size.x, certain_y - inner.position.y), Color(PackPalette.DANGER, 0.2 + 0.35 * pulse))
	for y in tick_ys(inner, model.pace_ticks, model.quota):
		ci.draw_rect(Rect2(rect.position.x - 1.0, y - 0.5, rect.size.x + 2.0, 1), PackPalette.FOAM)
	if model.snap_flash > 0.0:
		ci.draw_rect(inner, Color(1, 1, 1, model.snap_flash))
	if model.stamp_alpha() > 0.0:
		var alpha := model.stamp_alpha()
		ci.draw_rect(rect.grow(2), Color(PackPalette.FOAM, alpha), false, 1.0)


# --- geometry (pure, tested) -----------------------------------------------------------------

## Where `points` of `quota` reach up a vertical tube: the foot at zero, the head when full.
static func y_for(inner: Rect2, points: float, quota: int) -> float:
	if quota <= 0:
		return inner.position.y
	return inner.end.y - inner.size.y * clampf(points / quota, 0.0, 1.0)


static func tick_ys(inner: Rect2, ticks: Array[int], quota: int) -> Array[float]:
	var ys: Array[float] = []
	for tick in ticks:
		ys.append(y_for(inner, tick, quota))
	return ys


## 45-degree stripes (as pairs of points) filling a vertical tube between `top` and
## `bottom` and never leaving it.
static func column_hatch_lines(inner: Rect2, top: float, bottom: float, spacing: float) -> Array:
	var lines: Array = []
	if bottom <= top:
		return lines
	var width := inner.size.x
	var start := top - width
	while start < bottom:
		var from_t := maxf(0.0, top - start)
		var to_t := minf(width, bottom - start)
		if to_t > from_t:
			lines.append([
				Vector2(inner.position.x + from_t, start + from_t),
				Vector2(inner.position.x + to_t, start + to_t)])
		start += spacing
	return lines

static func x_for(inner: Rect2, points: float, quota: int) -> float:
	if quota <= 0:
		return inner.end.x
	return inner.position.x + inner.size.x * clampf(points / quota, 0.0, 1.0)


static func tick_positions(inner: Rect2, ticks: Array[int], quota: int) -> Array[float]:
	var xs: Array[float] = []
	for tick in ticks:
		xs.append(x_for(inner, tick, quota))
	return xs


## 45-degree stripes (as pairs of points) that fill the glass between x0 and x1 and
## never leave it.
static func hatch_lines(inner: Rect2, x0: float, x1: float, spacing: float) -> Array:
	var lines: Array = []
	if x1 <= x0:
		return lines
	var height := inner.size.y
	var start := x0 - height
	while start < x1:
		var from_t := maxf(0.0, (x0 - start) / height)
		var to_t := minf(1.0, (x1 - start) / height)
		if to_t > from_t:
			lines.append([
				Vector2(start + from_t * height, inner.end.y - from_t * height),
				Vector2(start + to_t * height, inner.end.y - to_t * height)])
		start += spacing
	return lines


static func question_x(x0: float, x1: float) -> float:
	return (x0 + x1) / 2.0 if x1 - x0 >= 12.0 else x1 + 2.0


static func bell_positions(right_x: float, count: int) -> Array[float]:
	var xs: Array[float] = []
	for i in count:
		xs.append(right_x - BELL_HALF - (count - 1 - i) * BELL_PITCH)
	return xs


# --- drawing parts -----------------------------------------------------------------------------

static func _ghost(ci: CanvasItem, inner: Rect2, gold_x: float, certain_x: float, possible_x: float, model: LedgerModel) -> void:
	if certain_x > gold_x:
		ci.draw_rect(Rect2(gold_x, inner.position.y, certain_x - gold_x, inner.size.y), Color(UiKit.GOLD, 0.2))
		for line in hatch_lines(inner, gold_x, certain_x, HATCH_SPACING):
			ci.draw_line(line[0], line[1], Color(UiKit.GOLD, 0.85), 1.0)
	if possible_x > certain_x and model.ghost_is_range:
		ci.draw_rect(Rect2(certain_x, inner.position.y, possible_x - certain_x, inner.size.y), Color(UiKit.GOLD, 0.08))
		for line in hatch_lines(inner, certain_x, possible_x, HATCH_SPACING * 2.0):
			ci.draw_line(line[0], line[1], Color(UiKit.GOLD, 0.45), 1.0)
		var size := _figure_size(inner)
		var x := question_x(certain_x, possible_x)
		UiKit.number_outlined(ci, Vector2(x - UiKit.number_width("?", size) / 2.0, inner.end.y - 1.0), "?", size, UiKit.INK, OUTLINE)


static func _figure_size(inner: Rect2) -> int:
	return clampi(int(inner.size.y), 8, 12)


static func _figures(ci: CanvasItem, inner: Rect2, model: LedgerModel) -> void:
	var size := _figure_size(inner)
	var label := model.label
	if model.shown_banked >= 0.0:
		label = LedgerModel.label_for(roundi(model.shown_banked), model.ghost_known, model.unknown_count, model.quota)
	var width := UiKit.number_width(label, size)
	var baseline := inner.position.y + inner.size.y / 2.0 + size * 0.36
	UiKit.number_outlined(ci, Vector2(inner.position.x + (inner.size.x - width) / 2.0, baseline), label, size, UiKit.INK, OUTLINE)


static func _stamp(ci: CanvasItem, inner: Rect2, alpha: float) -> void:
	var width := UiKit.text_width("QUOTA MET", 8) + 8.0
	var plate := Rect2(inner.get_center() - Vector2(width / 2.0, inner.size.y / 2.0 - 0.5), Vector2(width, maxf(inner.size.y - 1.0, 9.0)))
	var grown := plate.grow((1.0 - alpha) * 3.0)
	ci.draw_rect(grown, Color(UiKit.GLASS, alpha))
	ci.draw_rect(grown, Color(UiKit.GOOD, alpha), false, 1.0)
	UiKit.text_in(ci, plate, "QUOTA MET", 8, Color(UiKit.GOOD, alpha))


static func _bell(ci: CanvasItem, centre: Vector2, pip: int, time: float) -> void:
	var dome := PackedVector2Array([Vector2(-4, 3), Vector2(-4, 0), Vector2(-2.5, -3), Vector2(0, -4), Vector2(2.5, -3), Vector2(4, 0), Vector2(4, 3)])
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for point in dome:
		outer.append(centre + point * 1.25)
		inner.append(centre + point)
	var body := UiKit.BRASS
	match pip:
		LedgerModel.Pip.USED:
			body = UiKit.BRASS_DARK
		LedgerModel.Pip.CURRENT:
			body = UiKit.BRASS_LIGHT
	ci.draw_colored_polygon(outer, UiKit.BRASS_SHADOW)
	ci.draw_colored_polygon(inner, body)
	ci.draw_rect(Rect2(centre + Vector2(-5, 3), Vector2(10, 2)), UiKit.VERDIGRIS if pip == LedgerModel.Pip.USED else body.lightened(0.25))
	ci.draw_circle(centre + Vector2(0, 6), 1.2, UiKit.BRASS_SHADOW if pip != LedgerModel.Pip.CURRENT else UiKit.GOLD)
	if pip == LedgerModel.Pip.CURRENT:
		var pulse := 0.5 + 0.5 * sin(time * 5.0)
		ci.draw_arc(centre + Vector2(0, 0.5), 7.0, 0.0, TAU, 16, Color(UiKit.GOLD, 0.35 + 0.5 * pulse), 1.0)
