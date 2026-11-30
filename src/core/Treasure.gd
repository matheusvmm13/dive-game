class_name Treasure
extends RefCounted

## A treasure instance. Tier fixes weight and oxygen penalty; points are rolled
## within the tier's range by the trench generator.

## Per-tier weight and per-turn O2 penalty (GDD §3).
const TIER_STATS := {
	1: {"weight": 1, "o2_penalty": 1},
	2: {"weight": 1, "o2_penalty": 1},
	3: {"weight": 1, "o2_penalty": 2},
	4: {"weight": 2, "o2_penalty": 2},
}

## Inclusive point range per tier (x = min, y = max).
const POINT_RANGES := {
	1: Vector2i(2, 5),
	2: Vector2i(6, 10),
	3: Vector2i(11, 16),
	4: Vector2i(18, 26),
}

var tier: int
var points: int
var weight: int
var o2_penalty: int

## Per-dive effects (Salvage Magnet, Ballast Balloon). Reset when a dive starts.
var weightless: bool = false
var o2_free: bool = false

## Salvage at S >= 6 grabs loot whose drain is ignored for the turn it was taken.
var drain_exempt_this_turn: bool = false


static func of_tier(tier_value: int, point_value: int) -> Treasure:
	assert(TIER_STATS.has(tier_value))
	var treasure := Treasure.new()
	treasure.tier = tier_value
	treasure.points = point_value
	treasure.weight = TIER_STATS[tier_value].weight
	treasure.o2_penalty = TIER_STATS[tier_value].o2_penalty
	return treasure


func effective_weight() -> int:
	return 0 if weightless else weight


func reset_dive_effects() -> void:
	weightless = false
	o2_free = false
	drain_exempt_this_turn = false


func clone() -> Treasure:
	var copy := Treasure.of_tier(tier, points)
	copy.weight = weight
	copy.o2_penalty = o2_penalty
	copy.weightless = weightless
	copy.o2_free = o2_free
	copy.drain_exempt_this_turn = drain_exempt_this_turn
	return copy
