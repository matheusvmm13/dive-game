class_name TilePainter
extends RefCounted

## One trench tile as a plate with a crisp dark pixel outline. The left end is a badge well holding the
## tile's silhouette (TileBadges: dune, coral, vent, current, tier shapes, chest); relic
## tiles add a numeral cartouche I-V and one pip per dot; a short caption follows.
## Nothing relies on colour alone.

const SAND := Color("#C9A66B")
const SLATE := Color("#56688A")
const CORAL_PLATE := Color("#7A3A57")
const VENT_PLATE := Color("#4A2A22")
const STACK_PLATE := Color("#4A3B14")

const WELL_WIDTH := 17.0
const GRAIN_ALPHA := 0.22
const RUIN_ALPHA := 0.4


static func paint(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, background: Color, time: float) -> void:
	var narrow := rect.size.x < 120.0
	var centre_y := rect.position.y + rect.size.y / 2.0
	var badge := TileBadges.for_cell(cell)
	UiKit.bevel(ci, rect, _plate_colour(cell, background))
	if cell.is_sand:
		_sand_speckle(ci, rect, cell.depth)
	else:
		_rock_grain(ci, rect, cell.is_stack)
	ci.draw_rect(rect, PixelAtlas.OUTLINE if not cell.is_stack else UiKit.GOLD, false, 1.0)
	var well := Rect2(rect.position + Vector2(1, 1), Vector2(WELL_WIDTH, rect.size.y - 2))
	UiKit.well(ci, well, UiKit.GLASS.lerp(UiKit.BRASS_SHADOW, 0.4))
	BadgePainter.paint(ci, badge, well.get_center(), time)
	var x := well.end.x + 3.0
	if cell.current_dir != 0:
		_current_flow(ci, cell, rect, centre_y, time)
	if badge.numeral != "":
		x = _numeral(ci, badge, x, centre_y)
	var caption := TileLabels.for_cell(cell, narrow)
	if badge.pips > 0:
		var after_pips := x + badge.pips * 4.0 + 2.0
		if after_pips + UiKit.text_width(caption, 8) <= rect.end.x - 3.0:
			_pips(ci, badge, x, centre_y)
			x = after_pips
	if caption != "":
		var colour := UiKit.INK if (cell.points >= 0 or cell.is_stack) else Color(UiKit.INK, 0.85)
		UiKit.text(ci, Vector2(x, centre_y + 3.0), caption, 8, colour)


## Mossy rock from the pack's tileset tiled faintly over every plate that is not sand, so
## relics, coral and vents read as carved into the trench wall; a ruin stack gets the carved
## blue temple stone of Super Grotto Escape instead.
static func _rock_grain(ci: CanvasItem, rect: Rect2, ruin: bool = false) -> void:
	var rock := PackArt.cell("grotto_tiles", 1, 4) if ruin else PackArt.cell("tiles", 2, 2)
	if rock == null and ruin:
		rock = PackArt.cell("tiles", 2, 2)
	if rock == null:
		return
	var area := Rect2(rect.position.x + WELL_WIDTH + 2.0, rect.position.y + 1.0, rect.size.x - WELL_WIDTH - 3.0, rect.size.y - 2.0)
	var x := area.position.x
	while x < area.end.x:
		AtmospherePainter.blit_region(ci, rock.atlas, rock.region, Vector2(x, area.position.y), area, Color(1, 1, 1, RUIN_ALPHA if ruin else GRAIN_ALPHA))
		x += rock.region.size.x


## The roman numeral on a small parchment cartouche tinted by the tier. Returns the
## x where the next element starts.
static func _numeral(ci: CanvasItem, badge: TileBadges.Badge, x: float, centre_y: float) -> float:
	var width := UiKit.text_width(badge.numeral, 8) + 3.0
	var cartouche := Rect2(x, centre_y - 5.0, width, 10.0)
	ci.draw_rect(cartouche, UiKit.BRASS_SHADOW)
	ci.draw_rect(cartouche.grow(-1), badge.colour)
	UiKit.text_in(ci, cartouche, badge.numeral, 8, UiKit.PARCHMENT_INK)
	return cartouche.end.x + 3.0


static func _pips(ci: CanvasItem, badge: TileBadges.Badge, x: float, centre_y: float) -> void:
	for i in badge.pips:
		var pip := Rect2(x + i * 4.0, centre_y - 1.5, 3, 3)
		ci.draw_rect(pip.grow(1), UiKit.BRASS_SHADOW)
		ci.draw_rect(pip, badge.colour)


static func _plate_colour(cell: TrenchLayout.Cell, background: Color) -> Color:
	if cell.is_stack:
		return STACK_PLATE
	if cell.has_coral:
		return CORAL_PLATE.lerp(background, 0.25)
	if cell.has_vent:
		return VENT_PLATE.lerp(background, 0.2)
	if cell.current_dir != 0:
		return background.lightened(0.1).lerp(UiKit.BRASS_SHADOW, 0.25)
	if cell.dots > 0:
		return SLATE.lerp(background, 0.35)
	return SAND.lerp(background, 0.22).darkened(clampf(cell.depth * 0.025, 0.0, 0.3))


static func _sand_speckle(ci: CanvasItem, rect: Rect2, depth: int) -> void:
	for i in 7:
		var x := rect.position.x + 20.0 + UiKit.noise(depth * 11 + i) * (rect.size.x - 24.0)
		var y := rect.position.y + 3.0 + UiKit.noise(depth * 17 + i + 3) * (rect.size.y - 6.0)
		ci.draw_rect(Rect2(x, y, 1, 1), Color(0, 0, 0, 0.18) if i % 2 == 0 else Color(1, 1, 1, 0.16))


## A drifting row of chevrons on the right of a current tile so it also reads as moving.
static func _current_flow(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, centre_y: float, time: float) -> void:
	var down := cell.current_dir == Direction.DOWN
	var accent := DepthPalette.accent(cell.depth)
	var flow := fposmod(time * 1.4, 1.0)
	var count := 2 if rect.size.x < 120.0 else 3 + cell.current_strength
	for i in count:
		var x := rect.end.x - 10.0 - i * 9.0
		var alpha := 0.35 + 0.65 * (1.0 - absf(fposmod(i * 0.25 + flow, 1.0) - 0.5) * 2.0)
		UiKit.chevron(ci, Vector2(x, centre_y), 3.0, down, Color(accent, alpha))
