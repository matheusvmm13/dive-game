class_name SonarCard
extends RefCounted

## Sonar. Reveals the tier, identity and exact points of the X nearest face-down
## mystery tiles ahead (deeper). L2 reveals X+2 and pays a power_cell when a 4- or
## 5-dot tile shows. Silt Cloud tiles are handled in S1-07.

const LEVEL_TWO_BONUS := 2
const POWER_CELL_DOT_THRESHOLD := 4


static func count(dive: TurnResolver, strength: int) -> int:
	var bonus := LEVEL_TWO_BONUS if dive.run.level_of(ConveyorState.ID_SONAR) >= RunState.LEVEL_II else 0
	return strength + bonus


static func targets(dive: TurnResolver, strength: int) -> Array[TrenchGraph.TileAt]:
	var found: Array[TrenchGraph.TileAt] = []
	for entry in dive.trench.tiles_below(dive.depth):
		if found.size() >= count(dive, strength):
			break
		if entry.tile.is_unrevealed_mystery():
			found.append(entry)
	return found


static func play(dive: TurnResolver, strength: int) -> void:
	var revealed: Array[TrenchTile] = []
	var rich_find := false
	for entry in targets(dive, strength):
		## Silt Cloud counts toward X but stays hidden (TILE-009).
		if entry.tile.has_silt_cloud:
			continue
		revealed.append(entry.tile)
		for treasure in entry.tile.treasures:
			treasure.known = true
			treasure.known_identity = true
		if entry.tile.highest_dots() >= POWER_CELL_DOT_THRESHOLD:
			rich_find = true
	if revealed.is_empty():
		return
	dive.reveal_tiles(revealed)
	if rich_find and dive.run.level_of(ConveyorState.ID_SONAR) >= RunState.LEVEL_II:
		dive.conveyor.gain_power_cell()
