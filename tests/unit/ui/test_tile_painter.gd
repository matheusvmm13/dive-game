extends GutTest


func _cell(tile: TrenchTile, depth: int = 3) -> TrenchLayout.Cell:
	return TrenchLayout.Cell.new(tile, depth)


func test_each_tile_kind_is_told_apart():
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.sand())), TileTextures.Kind.SAND)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.coral())), TileTextures.Kind.CORAL)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.vent())), TileTextures.Kind.VENT)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.current(Direction.DOWN))), TileTextures.Kind.CURRENT)
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.mystery(Treasure.of_dots(3, 8)))), TileTextures.Kind.RELIC)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5)]
	assert_eq(TilePainter.kind_of(_cell(TrenchTile.ruin_stack(loot))), TileTextures.Kind.STACK)


func test_a_tile_is_whole_square_cells_wide_and_one_cell_tall():
	assert_eq(UiMetrics.TILE_SIZE.y, float(TileTextures.SIZE))
	assert_eq(fmod(UiMetrics.TILE_SIZE.x, TileTextures.SIZE), 0.0)
	assert_eq(fmod(UiMetrics.LANE_SIZE.x, TileTextures.SIZE), 0.0)
	assert_eq(TilePainter.squares_across(UiMetrics.TILE_SIZE.x), 11)
	assert_eq(TilePainter.squares_across(UiMetrics.LANE_SIZE.x), 5)


func test_variants_are_steady_and_vary_along_a_tile():
	var cell := _cell(TrenchTile.sand(), 4)
	var seen := {}
	for i in 11:
		var variant := TilePainter.variant_at(cell, i)
		assert_eq(variant, TilePainter.variant_at(cell, i), "steady")
		assert_between(variant, 0, TileTextures.VARIANTS - 1)
		seen[variant] = true
	assert_gt(seen.size(), 1, "a long tile does not repeat one square")


func test_dots_are_big_ordered_and_stay_inside_a_lane_tile():
	var rect := UiMetrics.tile_rect(2, 0, TrenchLayout.LEFT)
	for i in 5:
		var dot := TilePainter.dot_rect(rect, i)
		assert_gte(dot.size.x, 6.0)
		assert_true(rect.encloses(dot), "dot %d is on the tile" % i)
		if i > 0:
			assert_gt(dot.position.x, TilePainter.dot_rect(rect, i - 1).end.x, "dot %d clears dot %d" % [i, i - 1])


func test_the_tile_code_writes_no_caption_words_and_draws_no_sprites():
	var source := FileAccess.get_file_as_string("res://src/ui/draw/TilePainter.gd")
	assert_false(source.contains("TileLabels"), "captions are gone")
	assert_false(source.contains("UiKit.text("), "tiles carry figures only")
	assert_false(source.contains("PixelAtlas") or source.contains("BadgePainter"), "squares carry texture, not icons")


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
	TileTextures.reset()
	holder.queue_redraw()
	await wait_process_frames(2)
	PackArt.root = saved
	PackArt.reset()
	TileTextures.reset()
	assert_true(true)
