class_name BadgeSheet
extends Control

## Dev tool: a clean sheet with one tile of every kind (wide, then lane width) so the
## badge shapes, colours and numerals can be judged side by side.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var background := DepthPalette.background(4)
	draw_rect(Rect2(0, 0, 270, 480), background)
	var time := Time.get_ticks_msec() / 1000.0
	UiKit.text(self, Vector2(0, 14), "TILE KEY", 8, UiKit.INK, 270.0, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 22.0
	for cell in _wide_cells():
		TilePainter.paint(self, cell, Rect2(37, y, 196, 14), background, time)
		y += 17.0
	y += 6.0
	var lane_cells := _lane_cells()
	for i in lane_cells.size():
		var x := 37.0 if i % 2 == 0 else 137.0
		TilePainter.paint(self, lane_cells[i], Rect2(x, y, 96, 14), background, time)
		if i % 2 == 1:
			y += 17.0


static func _cells(tiles: Array[TrenchTile]) -> Array[TrenchLayout.Cell]:
	var cells: Array[TrenchLayout.Cell] = []
	for i in tiles.size():
		cells.append(TrenchLayout.Cell.new(tiles[i], i + 3))
	return cells


static func _wide_cells() -> Array[TrenchLayout.Cell]:
	var tiles: Array[TrenchTile] = [
		TrenchTile.sand(), TrenchTile.coral(), TrenchTile.vent(),
		TrenchTile.current(Direction.DOWN), TrenchTile.current(Direction.UP), TrenchTile.current(Direction.DOWN, 2),
	]
	for dots in range(1, 6):
		tiles.append(TrenchTile.mystery(Treasure.of_dots(dots, dots * 3)))
	var revealed := TrenchTile.mystery(Treasure.of_dots(3, 8))
	revealed.revealed = true
	tiles.append(revealed)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 12)]
	tiles.append(TrenchTile.ruin_stack(loot))
	return _cells(tiles)


static func _lane_cells() -> Array[TrenchLayout.Cell]:
	var tiles: Array[TrenchTile] = [
		TrenchTile.sand(), TrenchTile.coral(), TrenchTile.vent(), TrenchTile.current(Direction.UP),
		TrenchTile.mystery(Treasure.of_dots(1, 2)), TrenchTile.mystery(Treasure.of_dots(5, 16)),
	]
	var revealed := TrenchTile.mystery(Treasure.of_dots(4, 12))
	revealed.revealed = true
	tiles.append(revealed)
	var loot: Array[Treasure] = [Treasure.of_dots(3, 8), Treasure.of_dots(5, 16)]
	tiles.append(TrenchTile.ruin_stack(loot))
	return _cells(tiles)
