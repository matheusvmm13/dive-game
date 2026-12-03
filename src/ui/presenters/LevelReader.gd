@tool
class_name LevelReader
extends RefCounted

## Turns a painted level scene into a LevelData. The painted TileMapLayers are the
## source of truth; atlas coordinates map to tile kinds through TrenchTileset.ATLAS.
##
## Layer conventions (both layers use assets/tiles/trench_tileset.tres):
##  - Path:  one column at x = 0. Row y = 1 is the first tile below the submarine and
##           rows must be contiguous. Row y = 0 is the submarine berth and is ignored.
##  - Walls: any column except 0, same rows as the path. Only WALL_* tiles count.

const PATH_NODE := "Path"
const WALLS_NODE := "Walls"


## Load a level scene and read it. Returns null when the scene is missing or has no layers.
static func read_scene_path(path: String) -> LevelData:
	ContentLoader.ensure()
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var root := packed.instantiate()
	var data := read_root(root)
	root.free()
	return data


## Read an instantiated level scene (a LevelScene root, or any node with Path/Walls
## children and an optional `data` property).
static func read_root(root: Node) -> LevelData:
	var path_layer := root.get_node_or_null(PATH_NODE) as TileMapLayer
	if path_layer == null:
		return null
	var base: LevelData = root.get("data") as LevelData
	return read_layers(path_layer, root.get_node_or_null(WALLS_NODE) as TileMapLayer, base)


static func read_layers(path_layer: TileMapLayer, walls_layer: TileMapLayer, base: LevelData) -> LevelData:
	var data: LevelData = base.duplicate() if base != null else LevelData.new()
	data.path_kinds = PackedInt32Array()
	data.walls = {}
	data.read_issues = PackedStringArray()
	var by_row := {}
	var last_row := 0
	for cell in path_layer.get_used_cells():
		var kind := _kind_of(path_layer, cell)
		if cell.y == 0:
			continue
		if cell.x != 0:
			data.read_issues.append("Path tile at column %d, row %d is off the swim column: keep the path in column 0." % [cell.x, cell.y])
			continue
		if cell.y < 0:
			data.read_issues.append("Path tile above the submarine (row %d) is ignored." % cell.y)
			continue
		if not LevelData.PLAYABLE_KINDS.has(kind):
			data.read_issues.append("Row %d is not a playable tile (use sand, relic, coral, vent or current)." % cell.y)
			continue
		by_row[cell.y] = kind
		last_row = maxi(last_row, cell.y)
	for row in range(1, last_row + 1):
		if not by_row.has(row):
			data.read_issues.append("Gap in the path at row %d: paint every row down to the last tile." % row)
			by_row[row] = TrenchTileset.Kind.SAND
		data.path_kinds.append(by_row[row])
	if walls_layer != null:
		for cell in walls_layer.get_used_cells():
			var kind := _kind_of(walls_layer, cell)
			if cell.x == 0:
				data.read_issues.append("Wall tile in the swim column (row %d) is ignored." % cell.y)
			elif not TrenchTileset.WALL_KINDS.has(kind):
				data.read_issues.append("Tile at column %d, row %d on Walls is not a wall tile." % [cell.x, cell.y])
			elif cell.y >= 0:
				data.walls[cell] = kind
	return data


static func _kind_of(layer: TileMapLayer, cell: Vector2i) -> int:
	if layer.get_cell_source_id(cell) != TrenchTileset.SOURCE_ID:
		return -1
	return TrenchTileset.kind_at_atlas(layer.get_cell_atlas_coords(cell))
