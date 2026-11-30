class_name SonarCard
extends RefCounted

## Sonar play: reveal Mystery Tiles, draw gadgets (via TurnResolver.gadgets_drawn)
## and, at Level II with S >= 3, nudge the conveyor. With no explicit targets it
## scans the nearest unrevealed tiles below the player. Validated before mutating.


static func play(dive: TurnResolver, slot_index: int, batteries_spent: int, targets: Array[TrenchTile] = [], nudge_slot: int = 0) -> bool:
	var strength := dive.card_strength(ConveyorState.ID_SONAR, slot_index, batteries_spent)
	if strength < 0:
		return false
	var level := dive.run.level_of(ConveyorState.ID_SONAR)
	if nudge_slot != 0 and not _nudge_is_legal(dive, nudge_slot, strength, level):
		return false

	var scan_count := ActionCards.sonar_scan_count(strength, level)
	var in_range: Array[TrenchGraph.TileAt] = []
	for entry in dive.trench.all_tiles(dive.lane_choices):
		if entry.tile.is_unrevealed_mystery() and ActionCards.sonar_in_range(entry.depth, dive.depth, strength, level):
			in_range.append(entry)

	var scanned: Array[TrenchTile] = []
	if targets.is_empty():
		for entry in in_range:
			if entry.depth > dive.depth and scanned.size() < scan_count:
				scanned.append(entry.tile)
	else:
		if targets.size() > scan_count:
			return false
		for tile in targets:
			if scanned.has(tile) or not in_range.any(func(entry): return entry.tile == tile):
				return false
			scanned.append(tile)

	dive.commit_card(slot_index, batteries_spent)
	for tile in scanned:
		tile.revealed = true
	if nudge_slot != 0:
		dive.conveyor.swap_adjacent(nudge_slot)
	if ActionCards.sonar_battery_bonus(strength, level) > 0:
		dive.conveyor.gain_battery()
	if not scanned.is_empty():
		dive.tiles_revealed.emit(scanned)
	var draw := ActionCards.sonar_gadget_draw(strength, level)
	if draw.x > 0:
		dive.gadgets_drawn.emit(draw.x, draw.y)
	return true


static func _nudge_is_legal(dive: TurnResolver, nudge_slot: int, strength: int, level: int) -> bool:
	return ActionCards.sonar_nudge_available(strength, level) \
		and nudge_slot >= 1 and nudge_slot < dive.conveyor.slots.size()
