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
	if cell.current_dir != 0:
		var strong := cell.current_strength > 1
		if narrow:
			return "CURRENT"
		return "CURRENT x%d" % cell.current_strength if strong else "CURRENT"
	if cell.dots > 0:
		if cell.points >= 0:
			return "%d PTS" % cell.points if narrow else "RELIC %d PTS" % cell.points
		return "" if narrow else "HIDDEN RELIC"
	return "" if narrow else "SAND"
