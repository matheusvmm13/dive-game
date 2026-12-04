class_name TileLabels
extends RefCounted

## The caption written on a trench tile so every kind reads at a glance. Narrow
## lane tiles get the short form (or nothing, when the drawn dots say it all).


static func for_cell(cell: TrenchLayout.Cell, narrow: bool = false) -> String:
	if cell.is_stack:
		return "STACK x%d" % cell.treasure_count if narrow else "RUIN STACK x%d %d PTS" % [cell.treasure_count, maxi(cell.points, 0)]
	if cell.has_coral:
		return "CORAL +1" if narrow else "CORAL +1 MOVE"
	if cell.has_vent:
		return "VENT +2" if narrow else "VENT +2 O2"
	if cell.has_cable_snag:
		return "SNAG +1" if narrow else "SNAG +1 MOVE"
	if cell.has_toxic_pocket:
		return "TOXIC -2" if narrow else "TOXIC -2 O2"
	if cell.has_sealed_case:
		return "CASE +1" if narrow else "CASE +1 CELL"
	if cell.current_dir != 0:
		return "CURRENT"
	if cell.dots > 0:
		if not cell.revealed:
			return "" if narrow else ("SILT: NO SONAR" if cell.has_silt_cloud else "HIDDEN RELIC")
		if cell.points >= 0:
			return "%d PTS" % cell.points if narrow else "RELIC %d PTS" % cell.points
		return "" if narrow else "RELIC %s" % TileBadges.roman(cell.dots)
	return "" if narrow else "SAND"
