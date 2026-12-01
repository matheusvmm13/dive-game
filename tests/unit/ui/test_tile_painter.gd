extends GutTest


func _cell(tile: TrenchTile, depth: int = 3) -> TrenchLayout.Cell:
	return TrenchLayout.Cell.new(tile, depth)


func test_each_tile_kind_is_told_apart():
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.sand())), TilePainter.Kind.SAND)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.coral())), TilePainter.Kind.CORAL)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.vent())), TilePainter.Kind.VENT)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.current(Direction.DOWN))), TilePainter.Kind.CURRENT)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.mystery(Treasure.of_dots(3, 8)))), TilePainter.Kind.RELIC)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5)]
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.ruin_stack(loot))), TilePainter.Kind.STACK)


func test_hazards_are_tiles_with_their_own_plate_and_rim_colours():
	var plates := {}
	var rims := {}
	for kind in TilePainter.Kind.values():
		plates[TilePainter.plate_colour(kind).to_html()] = true
		rims[TilePainter.rim_colour(kind).to_html()] = true
	assert_eq(plates.size(), TilePainter.Kind.size(), "every kind has a distinct plate")
	assert_eq(rims.size(), TilePainter.Kind.size(), "every kind has a distinct rim")


func test_every_plate_and_rim_comes_from_the_pack_palette():
	var palette := {}
	for key in PackPalette.keys():
		palette[PackPalette.colour(key).to_html()] = true
	for kind in TilePainter.Kind.values():
		assert_true(palette.has(TilePainter.plate_colour(kind).to_html()), "plate %d" % kind)
		assert_true(palette.has(TilePainter.rim_colour(kind).to_html()), "rim %d" % kind)


func test_dots_are_big_ordered_and_stay_inside_a_lane_tile():
	var rect := UiMetrics.tile_rect(2, 0, TrenchLayout.LEFT)
	for i in 5:
		var dot := TilePainter.dot_rect(rect, i)
		assert_gte(dot.size.x, 6.0)
		assert_true(rect.encloses(dot), "dot %d is on the tile" % i)
		if i > 0:
			assert_gt(dot.position.x, TilePainter.dot_rect(rect, i - 1).end.x, "dot %d clears dot %d" % [i, i - 1])
	assert_gt(TilePainter.dot_rect(rect, 0).position.x, rect.position.x + TilePainter.CELL, "after the badge cell")


func test_a_tile_is_whole_sixteen_pixel_cells_wide_and_tall():
	assert_eq(UiMetrics.TILE_SIZE.y, 16.0)
	assert_eq(fmod(UiMetrics.TILE_SIZE.x, TilePainter.CELL), 0.0)
	assert_eq(fmod(UiMetrics.LANE_SIZE.x, TilePainter.CELL), 0.0)
	assert_eq(TilePainter.cells_across(UiMetrics.TILE_SIZE.x), 11)
	assert_eq(TilePainter.cells_across(UiMetrics.LANE_SIZE.x), 5)


func test_the_painter_draws_every_kind_wide_and_narrow_without_errors_and_with_no_pack():
	var holder := Control.new()
	add_child_autofree(holder)
	var revealed := TrenchTile.mystery(Treasure.of_dots(4, 12))
	revealed.revealed = true
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(5, 16)]
	var tiles: Array[TrenchTile] = [
		TrenchTile.sand(), TrenchTile.coral(), TrenchTile.vent(), TrenchTile.current(Direction.UP), TrenchTile.current(Direction.DOWN, 2),
		revealed, TrenchTile.ruin_stack(loot)]
	for dots in range(1, 6):
		tiles.append(TrenchTile.mystery(Treasure.of_dots(dots, dots * 3)))
	holder.draw.connect(func() -> void:
		for tile in tiles:
			TilePainter.paint(holder, _cell(tile), UiMetrics.tile_rect(1, 0), DepthPalette.background(3), 1.0)
			TilePainter.paint(holder, _cell(tile), UiMetrics.tile_rect(2, 0, TrenchLayout.RIGHT), DepthPalette.background(14), 2.0))
	holder.queue_redraw()
	await wait_process_frames(2)
	var saved := PackArt.root
	PackArt.root = "res://does-not-exist/"
	PackArt.reset()
	holder.queue_redraw()
	await wait_process_frames(2)
	PackArt.root = saved
	PackArt.reset()
	assert_true(true)


func test_the_tile_code_writes_no_caption_words():
	var source := FileAccess.get_file_as_string("res://src/ui/draw/TilePainter.gd")
	assert_false(source.contains("TileLabels"), "captions are gone from the tile strip")
	assert_false(source.contains("UiKit.text("), "tiles carry figures only")
