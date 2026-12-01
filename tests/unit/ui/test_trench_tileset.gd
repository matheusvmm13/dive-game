extends GutTest

## The shared trench TileSet and the model -> tile mapping stay in step with the
## documented atlas IDs (assets/tiles/README.md).


func _cell(tile: TrenchTile, row: int = 1) -> TrenchLayout.Cell:
	var cell := TrenchLayout.Cell.new(tile, row)
	cell.row = row
	return cell


func test_tileset_resource_has_every_documented_atlas_tile():
	var tile_set := TrenchTileset.load_tileset()
	assert_not_null(tile_set)
	assert_eq(tile_set.tile_size, Vector2i(TrenchTileset.TILE_PX, TrenchTileset.TILE_PX))
	var source := tile_set.get_source(TrenchTileset.SOURCE_ID) as TileSetAtlasSource
	assert_not_null(source)
	assert_not_null(source.texture)
	for kind in TrenchTileset.Kind.values():
		var coords := TrenchTileset.atlas_coords(kind)
		assert_true(source.has_tile(coords), "atlas has a tile for kind %d at %s" % [kind, coords])
		var region := TrenchTileset.region(kind)
		assert_true(Rect2(Vector2.ZERO, source.texture.get_size()).encloses(region), "region %s inside the atlas PNG" % region)


func test_atlas_coords_are_unique_per_kind():
	var seen := {}
	for kind in TrenchTileset.Kind.values():
		var coords := TrenchTileset.atlas_coords(kind)
		assert_false(seen.has(coords), "coords %s used once" % coords)
		seen[coords] = true


func test_row_zero_is_the_submarine_berth():
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.sand(), 0)), TrenchTileset.Kind.SUB_BERTH)


func test_cell_kinds_map_to_tiles():
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.sand())), TrenchTileset.Kind.SAND)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.coral())), TrenchTileset.Kind.CORAL)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.vent())), TrenchTileset.Kind.VENT)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.current(Direction.DOWN))), TrenchTileset.Kind.CURRENT_DOWN)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.current(Direction.UP))), TrenchTileset.Kind.CURRENT_UP)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.mystery(Treasure.of_dots(1, 3)))), TrenchTileset.Kind.RELIC_1)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.mystery(Treasure.of_dots(2, 5)))), TrenchTileset.Kind.RELIC_2)
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.mystery(Treasure.of_dots(3, 8)))), TrenchTileset.Kind.RELIC_3)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5)]
	assert_eq(TrenchTileset.kind_for(_cell(TrenchTile.ruin_stack(loot))), TrenchTileset.Kind.RUIN_STACK)
