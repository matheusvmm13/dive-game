class_name WalkPlan
extends RefCounted

## The pure result of walking N movement points up or down the trench. Planning
## never touches the dive, so previews and the real walk share one calculation.

var start_depth: int
var end_depth: int
var direction: int
var points_spent: int = 0
## Depths of Brittle Coral smashed on the way (each costs one extra point).
var smashed: Array[int] = []
## Depths of Thermal Vents entered on the way.
var vents: Array[int] = []


func moved() -> int:
	return absi(end_depth - start_depth)


func surfaced() -> bool:
	return end_depth == 0 and start_depth > 0


static func plan(trench: TrenchGraph, start: int, dir: int, points: int) -> WalkPlan:
	var result := WalkPlan.new()
	result.start_depth = start
	result.end_depth = start
	result.direction = dir
	var remaining := points
	var depth := start
	while remaining > 0:
		var next := depth + dir
		if next < 0 or next > trench.length():
			break
		var tile := trench.tile_at(next)
		if tile != null and tile.has_coral and not result.smashed.has(next):
			result.smashed.append(next)
			remaining -= 1
			continue
		depth = next
		remaining -= 1
		if tile != null and tile.has_vent:
			result.vents.append(next)
	result.end_depth = depth
	result.points_spent = points - remaining
	return result
