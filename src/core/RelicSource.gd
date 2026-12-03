class_name RelicSource
extends RefCounted

## Rolls relic tier, identity and points from GameContent. Zone odds stay here
## until S3-03 moves them to zone_odds.tres. Core never calls load().

const ZONE_ODDS := {
	ChunkTemplate.Zone.A: [60, 40, 0, 0, 0],
	ChunkTemplate.Zone.B: [15, 40, 40, 5, 0],
	ChunkTemplate.Zone.C: [0, 10, 40, 40, 10],
	ChunkTemplate.Zone.D: [0, 0, 10, 45, 45],
}

static var content: GameContent


static func bind(next: GameContent) -> void:
	content = next


static func all_relics() -> Array[GameContent.RelicInfo]:
	var rows: Array[GameContent.RelicInfo] = []
	if content == null:
		return rows
	for id in content.relics:
		rows.append(content.relic(id))
	rows.sort_custom(func(a: GameContent.RelicInfo, b: GameContent.RelicInfo) -> bool: return a.number < b.number)
	return rows


static func of_tier(tier: int) -> Array[GameContent.RelicInfo]:
	var found: Array[GameContent.RelicInfo] = []
	for relic in all_relics():
		if relic.tier == tier:
			found.append(relic)
	return found


static func roll_tier(zone: int, rng: RandomNumberGenerator) -> int:
	var odds: Array = _percents(zone)
	var roll := rng.randi_range(1, 100)
	var cumulative := 0
	for index in odds.size():
		cumulative += int(odds[index])
		if roll <= cumulative:
			return index + 1
	return 5


static func _percents(zone: int) -> Array:
	var key: StringName = [&"a", &"b", &"c", &"d"][zone]
	for info in content.zones:
		if info.zone == key:
			var odds: Array = []
			for weight in info.tier_weights:
				odds.append(int(round(weight * 100.0)))
			return odds
	return ZONE_ODDS[zone]


static func pick_def(tier: int, rng: RandomNumberGenerator) -> GameContent.RelicInfo:
	var pool := of_tier(tier)
	return pool[rng.randi_range(0, pool.size() - 1)]


static func roll_treasure(zone: int, rng: RandomNumberGenerator) -> Treasure:
	var tier := roll_tier(zone, rng)
	var def := pick_def(tier, rng)
	var range_: Vector2i = Treasure.points_for(tier)
	var treasure := Treasure.of_dots(tier, rng.randi_range(range_.x, range_.y))
	treasure.relic_id = String(def.id)
	treasure.relic_name = def.display_name
	treasure.affinity = String(def.affinity_tool)
	return treasure
