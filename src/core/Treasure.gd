class_name Treasure
extends RefCounted

## A treasure instance. Its Dot Level (1-5) sets its point range; carrying any
## treasure costs 1 move and 1 oxygen per turn, whatever its dots (locked rules §4).

static func points_for(dot_level: int) -> Vector2i:
	for row in RelicSource.content.tiers:
		if row.tier == dot_level:
			return Vector2i(row.points_min, row.points_max)
	return Vector2i(0, 0)

var dots: int
var points: int
## Relic identity from RelicSource (empty for ad-hoc test treasures).
var relic_id: String = ""
var relic_name: String = ""
var affinity: String = ""

## Per-dive effects (Ballast Balloon, Salvage Magnet). Reset when a dive starts.
var weightless: bool = false
var o2_free: bool = false

## True while the treasure is part of the Abyssal Ruin Stack (one backpack slot).
var stacked: bool = false

## Exact points known (Sonar, face-up Lost Loot, Bench). Tier alone can show without this.
var known: bool = false
## Identity known (Sonar, Ping, Loaded Dice, or a pick-up).
var known_identity: bool = false


static func of_dots(dot_level: int, point_value: int) -> Treasure:
	assert(dot_level >= 1 and dot_level <= 5)
	var treasure := Treasure.new()
	treasure.dots = dot_level
	treasure.points = point_value
	return treasure


func effective_weight() -> int:
	return 0 if weightless else 1


func effective_drain() -> int:
	return 0 if o2_free else 1


func reset_dive_effects() -> void:
	weightless = false
	o2_free = false


func clone() -> Treasure:
	var copy := Treasure.of_dots(dots, points)
	copy.relic_id = relic_id
	copy.relic_name = relic_name
	copy.affinity = affinity
	copy.weightless = weightless
	copy.o2_free = o2_free
	copy.stacked = stacked
	copy.known = known
	copy.known_identity = known_identity
	return copy
