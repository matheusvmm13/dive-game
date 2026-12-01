class_name TilePainter
extends RefCounted

## One trench tile as a row of square 16x16 cells with a surface texture, like the grid
## squares of a tactical game: rippled sand, carved blue stone for relics, dark coral
## reef, cracked vent rock, running current, a ruin stack's brown stone in a gold frame.
## The material comes from the pack sheets (TileTextures); a thin grid line separates the
## squares. Relics carry one clear gold pip per dot (1 to 5) and, once known, their points
## as a bare figure. Hazards are tiles, not actors, and nothing is captioned.

const CELL := TileTextures.SIZE
const DOT_SIZE := 6
const DOT_PITCH := 9

## How strongly the lane the diver is not taking is dimmed.
const OFF_ROUTE := 0.5


static func kind_of(cell: TrenchLayout.Cell) -> int:
	if cell.is_stack:
		return TileTextures.Kind.STACK
	if cell.has_coral:
		return TileTextures.Kind.CORAL
	if cell.has_vent:
		return TileTextures.Kind.VENT
	if cell.current_dir != 0:
		return TileTextures.Kind.CURRENT
	if cell.dots > 0:
		return TileTextures.Kind.RELIC
	return TileTextures.Kind.SAND


## How many whole squares fit across a tile of this width.
static func squares_across(width: float) -> int:
	return maxi(floori(width / CELL), 1)


## Which texture variant square `index` of a tile wears: steady, and different from its
## neighbours so a long tile does not repeat visibly.
static func variant_at(cell: TrenchLayout.Cell, index: int) -> int:
	return posmod(cell.depth * 3 + index * 5 + cell.column * 2, TileTextures.VARIANTS)


## Where pip `index` of a tile goes (top-left), clear of the tile's left edge.
static func dot_rect(rect: Rect2, index: int) -> Rect2:
	return Rect2(rect.position.x + 5.0 + index * DOT_PITCH, rect.position.y + (rect.size.y - DOT_SIZE) / 2.0, DOT_SIZE, DOT_SIZE)


static func paint(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2, _background: Color, time: float) -> void:
	var kind := kind_of(cell)
	var count := squares_across(rect.size.x)
	var top := rect.position.y + (rect.size.y - CELL) / 2.0
	for i in count:
		var square := Rect2(rect.position.x + i * CELL, top, CELL, CELL)
		ci.draw_texture(TileTextures.texture(kind, variant_at(cell, i)), square.position)
		ci.draw_rect(Rect2(square.position, Vector2(CELL, 1)), Color(1, 1, 1, 0.1))
		ci.draw_rect(Rect2(square.end.x - 1, square.position.y, 1, CELL), Color(PackPalette.ROCK_DARK, 0.55))
		ci.draw_rect(Rect2(square.position.x, square.end.y - 1, CELL, 1), Color(PackPalette.ROCK_DARK, 0.55))
		_animate(ci, kind, cell, square, i, time)
	ci.draw_rect(rect, PackPalette.ROCK_DARK, false, 1.0)
	if kind == TileTextures.Kind.STACK:
		ci.draw_rect(rect, PackPalette.GOLD, false, 1.0)
	_dots(ci, cell, rect)
	_figure(ci, cell, kind, rect)


## What moves on a square: vent rock glows and lifts embers, a current runs its chevrons.
static func _animate(ci: CanvasItem, kind: int, cell: TrenchLayout.Cell, square: Rect2, index: int, time: float) -> void:
	match kind:
		TileTextures.Kind.VENT:
			var glow := 0.12 + 0.12 * (0.5 + 0.5 * sin(time * 2.4 + index * 1.7))
			ci.draw_rect(square, Color(PackPalette.EMBER, glow))
			if index % 3 == 1:
				var rise := fposmod(time * 0.8 + index * 0.31, 1.0)
				ci.draw_rect(Rect2(square.position.x + 6 + roundf(sin(time * 3.0 + index)), square.end.y - 3.0 - rise * 11.0, 1, 1), Color(PackPalette.GOLD_HOT, 1.0 - rise))
		TileTextures.Kind.CURRENT:
			var down := cell.current_dir == Direction.DOWN
			var wave := 0.35 + 0.65 * (1.0 - absf(fposmod(index * 0.17 + time * 1.2, 1.0) - 0.5) * 2.0)
			var centre := square.get_center()
			for layer in cell.current_strength:
				UiKit.chevron(ci, centre + Vector2(0, (layer - (cell.current_strength - 1) / 2.0) * 4.0), 3.0, down, Color(PackPalette.FOAM, wave))


## One pip per dot, big and outlined on a dark plate so 1 to 5 reads at a glance.
static func _dots(ci: CanvasItem, cell: TrenchLayout.Cell, rect: Rect2) -> void:
	if cell.dots <= 0:
		return
	var count := mini(cell.dots, floori((rect.size.x - CELL - 6.0) / DOT_PITCH))
	var plate := Rect2(dot_rect(rect, 0).position - Vector2(3, 2), Vector2(count * DOT_PITCH + 3, DOT_SIZE + 4))
	ci.draw_rect(plate, Color(PackPalette.ABYSS, 0.72))
	for i in count:
		var pip := dot_rect(rect, i)
		ci.draw_rect(pip.grow(1), PackPalette.ABYSS)
		ci.draw_rect(pip, PackPalette.GOLD)
		ci.draw_rect(Rect2(pip.position, Vector2(2, 2)), PackPalette.GOLD_PALE)


## A known point total, or a ruin stack's relic count, as a bare figure at the tile's end.
static func _figure(ci: CanvasItem, cell: TrenchLayout.Cell, kind: int, rect: Rect2) -> void:
	var label := ""
	if kind == TileTextures.Kind.STACK:
		label = "x%d" % cell.treasure_count
	elif cell.points >= 0:
		label = "%d" % cell.points
	if label == "":
		return
	var width := UiKit.number_width(label, 9)
	UiKit.number_outlined(ci, Vector2(rect.end.x - width - 3.0, rect.position.y + rect.size.y / 2.0 + 3.5), label, 9, PackPalette.WHITE, PackPalette.ABYSS)
