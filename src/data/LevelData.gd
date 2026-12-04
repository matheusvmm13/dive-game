@tool
class_name LevelData
extends Resource

## Everything about one authored level that is not a painted tile: dives, quota, the
## first-dive belt and the backdrop layers. These are @export fields, so the Inspector
## edits them with dropdowns and pickers (open a level scene, select the root node,
## expand "Data"). The tiles themselves are painted on the level scene's TileMapLayers
## (see LevelScene) and copied in by LevelReader when the level loads.

enum Belt { FULL, LESSON_1, LESSON_2 }

@export var title: String = ""
@export_range(2, 4) var dives: int = 3
@export_range(1, 99) var quota: int = 8
## First-dive belt. "Full" is the normal five cards; the lesson belts are shorter.
@export var belt: Belt = Belt.FULL

@export_group("Backdrop layers")
## Leave a layer empty to keep the default underwater art for it (see AbyssBackdrop).
@export var far_layer: Texture2D
@export var water_layer: Texture2D
@export var midground_layer: Texture2D
@export var seabed_layer: Texture2D
## More pictures stacked between the midground and the seabed (reef, kelp, ruins).
@export var extra_layers: Array[BackdropLayer] = []

## TrenchTileset.Kind of each swim-path row, depth 1 first. Filled by LevelReader.
var path_kinds: PackedInt32Array = PackedInt32Array()
## Painted terrain: Vector2i(column, row) -> TrenchTileset.Kind. Column 0 is the swim
## path, so walls live at other columns. Empty means "use the noise fallback".
var walls: Dictionary = {}
## Problems found while reading the painted layers (gaps, tiles that cannot be played).
var read_issues: PackedStringArray = PackedStringArray()

const PLAYABLE_KINDS: Array[int] = [
	TrenchTileset.Kind.SAND,
	TrenchTileset.Kind.RELIC_1,
	TrenchTileset.Kind.RELIC_2,
	TrenchTileset.Kind.RELIC_3,
	TrenchTileset.Kind.CORAL,
	TrenchTileset.Kind.VENT,
	TrenchTileset.Kind.CURRENT_DOWN,
	TrenchTileset.Kind.CURRENT_UP,
]


func belt_ids() -> Array[String]:
	match belt:
		Belt.LESSON_1:
			return ConveyorState.strings(ConveyorState.TUTORIAL_ORDER)
		Belt.LESSON_2:
			return ConveyorState.strings(ConveyorState.TUTORIAL_ORDER_SONAR)
	return [] as Array[String]


func length() -> int:
	return path_kinds.size()


func to_config() -> StratumConfig:
	return StratumConfig.new(dives, quota)


## A fresh trench each call, so a replay starts clean.
func to_graph() -> TrenchGraph:
	var graph := TrenchGraph.new()
	for kind in path_kinds:
		graph.add(_tile_for(kind))
	return graph


func has_walls() -> bool:
	return not walls.is_empty()


## The authored wall kind at `cell`, or -1.
func wall_at(cell: Vector2i) -> int:
	return walls.get(cell, -1)


## True when some wall is painted on `row` (that row skips the noise fallback).
func row_has_walls(row: int) -> bool:
	for cell: Vector2i in walls:
		if cell.y == row:
			return true
	return false


func has_custom_backdrop() -> bool:
	return far_layer != null or water_layer != null or midground_layer != null or seabed_layer != null \
		or not extra_layers.is_empty()


## Total points of every treasure on the path.
func loot_points() -> int:
	var total := 0
	for kind in path_kinds:
		var dots := dots_of(kind)
		if dots > 0:
			total += TutorialCampaign.POINTS[dots]
	return total


## Plain-language problems that make the level unplayable or unwinnable; empty is good.
func problems() -> PackedStringArray:
	var out := PackedStringArray(read_issues)
	if path_kinds.is_empty():
		out.append("The Path layer is empty: paint at least one tile below the submarine.")
	if dives < StratumConfig.MIN_DIVES or dives > StratumConfig.MAX_DIVES:
		out.append("Dives must be between %d and %d." % [StratumConfig.MIN_DIVES, StratumConfig.MAX_DIVES])
	if quota > loot_points():
		out.append("Quota %d is higher than all the loot on the path (%d points): unwinnable." % [quota, loot_points()])
	return out


static func dots_of(kind: int) -> int:
	match kind:
		TrenchTileset.Kind.RELIC_1:
			return 1
		TrenchTileset.Kind.RELIC_2:
			return 2
		TrenchTileset.Kind.RELIC_3:
			return 3
	return 0


static func _tile_for(kind: int) -> TrenchTile:
	var dots := dots_of(kind)
	if dots > 0:
		return TrenchTile.mystery(Treasure.of_dots(dots, TutorialCampaign.POINTS[dots]))
	match kind:
		TrenchTileset.Kind.CORAL:
			return TrenchTile.coral()
		TrenchTileset.Kind.VENT:
			return TrenchTile.vent()
		TrenchTileset.Kind.CURRENT_DOWN:
			return TrenchTile.current(Direction.DOWN)
		TrenchTileset.Kind.CURRENT_UP:
			return TrenchTile.current(Direction.UP)
	return TrenchTile.sand()
