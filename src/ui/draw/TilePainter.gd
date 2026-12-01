class_name TilePainter
extends RefCounted

## One trench tile as a strip of 16x16 cells, like Downwell's blocks. The first cell holds
## the tile's silhouette (TileBadges: dune, coral, vent, current, tier shapes, chest);
## the rest is the tile's own terrain in pack colours: speckled sand, carved rock, coral
## reef, a hot vent, running current or temple stone. Relics wear one clear pip per dot (1
## to 5) and, once known, their points as a bare figure. Hazards are tiles, not actors.
## No captions: nothing relies on colour alone, and the words live in tooltips.

enum Kind { SAND, RELIC, CORAL, VENT, CURRENT, STACK }

const CELL := 16
const DOT_SIZE := 6
const DOT_PITCH := 9
const GRAIN_ALPHA := 0.3
const STONE_ALPHA := 0.55
## How dim a tile on the lane the diver is not taking is drawn (alpha of the water).
const OFF_ROUTE := 0.5


static func kind_of(cell: TrenchLayout.Cell) -> int:
	if cell.is_stack:
		return Kind.STACK
	if cell.has_coral:
		return Kind.CORAL
	if cell.has_vent:
		return Kind.VENT
	if cell.current_dir != 0:
		return Kind.CURRENT
	if cell.dots > 0:
		return Kind.RELIC
	return Kind.SAND


## The plate colour of each kind: all from PackPalette and all different.
static func plate_colour(kind: int) -> Color:
	match kind:
		Kind.RELIC:
			return PackPalette.WATER
		Kind.CORAL:
			return PackPalette.CORAL_DARK
		Kind.VENT:
			return PackPalette.SAND_DARK
		Kind.CURRENT:
			return PackPalette.TWILIGHT
		Kind.STACK:
			return PackPalette.DEEP
	return PackPalette.SAND


## The rim of each kind, bright enough to read against the dark water.
static func rim_colour(kind: int) -> Color:
	match kind:
		Kind.RELIC:
			return PackPalette.VIOLET
		Kind.CORAL:
			return PackPalette.CORAL
		Kind.VENT:
			return PackPalette.EMBER
		Kind.CURRENT:
			return PackPalette.ACCENT
		Kind.STACK:
			return PackPalette.GOLD
	return PackPalette.SAND_LIGHT


## How many cells fit across a tile of this width, the badge cell included.
static func cells_across(width: float) -> int:
	return maxi(floori(width / CELL), 1)


## Where dot `index` of a tile that starts at `x` goes (top-left), after the badge cell.
static func dot_rect(rect: Rect2, index: int) -> Rect2:
	return Rect2(rect.position.x + CELL + 3.0 + index * DOT_PITCH, rect.position.y + (rect.size.y - DOT_SIZE) / 2.0, DOT_SIZE, DOT_SIZE)


static func paint(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, background: Color, time: float) -> void:
	var kind := kind_of(cell)
	var badge := TileBadges.for_cell(cell)
	_body(ci, kind, cell, rect, background, time)
	_badge_cell(ci, badge, kind, rect, time)
	_dots(ci, cell, badge, kind, rect)
	_figure(ci, cell, kind, rect)


static func _body(ci: CanvasItem, kind: int, cell: TrenchLayout.Cell, rect: Rect2, background: Color, time: float) -> void:
	var plate := plate_colour(kind).lerp(background, 0.04 + clampf(cell.depth * 0.006, 0.0, 0.12))
	ci.draw_rect(rect, plate)
	var body := Rect2(rect.position.x + CELL, rect.position.y, rect.size.x - CELL, rect.size.y)
	match kind:
		Kind.SAND:
			_sand_cells(ci, body, cell.depth)
		Kind.CURRENT:
			_grain(ci, body, "tiles", 2, 2, 0.18)
			_current_flow(ci, cell, body, time)
		Kind.STACK:
			_stone(ci, body)
		Kind.CORAL:
			_grain(ci, body, "tiles", 2, 2, GRAIN_ALPHA)
			_repeat_sprite(ci, "coral", body, 2, 0.6)
		Kind.VENT:
			_grain(ci, body, "tiles", 2, 2, GRAIN_ALPHA)
			_repeat_sprite(ci, "vent", body, 3, 0.55)
			_embers(ci, body, time)
		_:
			_grain(ci, body, "tiles", 2, 2, GRAIN_ALPHA)
	var rim := rim_colour(kind)
	ci.draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, 1), Color(rim, 0.9))
	ci.draw_rect(Rect2(rect.position.x + 1, rect.end.y - 2, rect.size.x - 2, 1), Color(0, 0, 0, 0.3))
	ci.draw_rect(rect, PackPalette.ROCK_DARK, false, 1.0)
	ci.draw_rect(Rect2(rect.position.x + CELL, rect.position.y + 1, 1, rect.size.y - 2), Color(PackPalette.ROCK_DARK, 0.7))
	if kind == Kind.STACK:
		ci.draw_rect(rect, PackPalette.GOLD, false, 1.0)


## The badge cell: a darker well with the tile's silhouette in it.
static func _badge_cell(ci: CanvasItem, badge: TileBadges.Badge, kind: int, rect: Rect2, time: float) -> void:
	var well := Rect2(rect.position + Vector2(1, 1), Vector2(CELL - 1, rect.size.y - 2))
	ci.draw_rect(well, Color(PackPalette.ABYSS, 0.78))
	BadgePainter.paint(ci, badge, well.get_center(), time)


## One pip per dot, big and outlined so 1 to 5 reads at a glance.
static func _dots(ci: CanvasItem, cell: TrenchLayout.Cell, badge: TileBadges.Badge, kind: int, rect: Rect2) -> void:
	if badge.pips <= 0 or cell.dots <= 0:
		return
	var count := mini(cell.dots, floori((rect.size.x - CELL - 22.0) / DOT_PITCH))
	for i in count:
		var pip := dot_rect(rect, i)
		ci.draw_rect(pip.grow(1), PackPalette.ABYSS)
		ci.draw_rect(pip, badge.colour)
		ci.draw_rect(Rect2(pip.position, Vector2(2, 2)), badge.colour.lightened(0.5))


## A known point total, or a ruin stack's relic count, as a bare figure at the tile's end.
static func _figure(ci: CanvasItem, cell: TrenchLayout.Cell, kind: int, rect: Rect2) -> void:
	var label := ""
	if kind == Kind.STACK:
		label = "x%d" % cell.treasure_count
	elif cell.points >= 0:
		label = "%d" % cell.points
	if label == "":
		return
	var width := UiKit.number_width(label, 9)
	UiKit.number_outlined(ci, Vector2(rect.end.x - width - 3.0, rect.position.y + rect.size.y / 2.0 + 3.5), label, 9, PackPalette.WHITE, PackPalette.ABYSS)


# --- terrain ------------------------------------------------------------------------------

## Speckled sand: light and dark grains laid out per cell from the depth, so it is steady.
static func _sand_cells(ci: CanvasItem, body: Rect2, depth: int) -> void:
	var cells := ceili(body.size.x / CELL)
	for c in cells:
		var origin := Vector2(body.position.x + c * CELL, body.position.y)
		var seed_n := depth * 31 + c * 7
		for i in 6:
			var x := origin.x + 1.0 + floorf(UiKit.noise(seed_n + i * 3) * (CELL - 3.0))
			var y := origin.y + 3.0 + floorf(UiKit.noise(seed_n + i * 5 + 1) * (CELL - 7.0))
			if x + 1.0 > body.end.x:
				continue
			ci.draw_rect(Rect2(x, y, 2 if i % 3 == 0 else 1, 1), PackPalette.SAND_LIGHT if i % 2 == 0 else PackPalette.SAND_DARK)
	ci.draw_rect(Rect2(body.position.x, body.position.y + 2, body.size.x, 1), Color(PackPalette.SAND_LIGHT, 0.7))


## A pack tile cell tiled faintly across `area`.
static func _grain(ci: CanvasItem, area: Rect2, sheet: String, column: int, row: int, alpha: float) -> void:
	var tile := PackArt.cell(sheet, column, row)
	if tile == null:
		return
	var x := area.position.x
	while x < area.end.x:
		AtmospherePainter.blit_region(ci, tile.atlas, tile.region, Vector2(x, area.position.y), area, Color(1, 1, 1, alpha))
		x += tile.region.size.x


## The carved blue temple stone of Super Grotto Escape (falls back to the mossy rock).
static func _stone(ci: CanvasItem, area: Rect2) -> void:
	if PackArt.cell("grotto_tiles", 1, 4) != null:
		_grain(ci, area, "grotto_tiles", 1, 4, STONE_ALPHA)
	else:
		_grain(ci, area, "tiles", 2, 2, STONE_ALPHA)


## A procedural sprite repeated across the body every `every` cells, drawn faintly.
static func _repeat_sprite(ci: CanvasItem, sprite: String, body: Rect2, every: int, alpha: float) -> void:
	var size := Vector2(PixelAtlas.size_of(sprite))
	var cells := ceili(body.size.x / CELL)
	for c in range(every - 1, cells, every):
		var centre := Vector2(body.position.x + c * CELL + CELL / 2.0, body.position.y + body.size.y / 2.0)
		if centre.x + size.x / 2.0 > body.end.x:
			continue
		ci.draw_texture(PixelAtlas.texture(sprite), (centre - size / 2.0).round(), Color(1, 1, 1, alpha))


## Pixels of heat lifting off a vent.
static func _embers(ci: CanvasItem, body: Rect2, time: float) -> void:
	for i in 4:
		var rise := fposmod(time * 0.7 + i * 0.27, 1.0)
		var x := body.position.x + 10.0 + i * 37.0 + roundf(sin(time * 3.0 + i) * 1.0)
		if x > body.end.x - 4.0:
			continue
		ci.draw_rect(Rect2(x, body.end.y - 3.0 - rise * (body.size.y - 6.0), 1, 1), Color(PackPalette.GOLD_HOT, 1.0 - rise))


## Chevrons filling the whole tile and pulsing along it, pointing the way it pushes.
static func _current_flow(ci: CanvasItem, cell: TrenchLayout.Cell, body: Rect2, time: float) -> void:
	var down := cell.current_dir == Direction.DOWN
	var flow := fposmod(time * 1.4, 1.0)
	var count := floori(body.size.x / 12.0)
	var strong := cell.current_strength > 1
	var tone := PackPalette.GOLD if strong else PackPalette.FOAM
	for i in count:
		var x := body.position.x + 8.0 + i * 12.0
		var alpha := 0.3 + 0.7 * (1.0 - absf(fposmod(i * 0.18 + flow, 1.0) - 0.5) * 2.0)
		UiKit.chevron(ci, Vector2(x, body.position.y + body.size.y / 2.0), 3.0, down, Color(tone, alpha))
