class_name RelicTable
extends RefCounted

## The 15 relics and the zone tier odds (GDD sections 5.4 and 5.6). Core constants
## until M3 moves them to data files. Identity has no rule effect except affinity.

class RelicDef:
	var id: String
	var display_name: String
	var tier: int
	var flavor: String
	## Tool id string (matches Tools constants; new tools arrive in S1-08/S1-09).
	var affinity: String

	func _init(relic_id: String, relic_name: String, relic_tier: int, line: String, tool_id: String) -> void:
		id = relic_id
		display_name = relic_name
		tier = relic_tier
		flavor = line
		affinity = tool_id


## Tier odds by zone, percent weights for dots 1..5 (sum 100).
const ZONE_ODDS := {
	ChunkTemplate.Zone.A: [60, 40, 0, 0, 0],
	ChunkTemplate.Zone.B: [15, 40, 40, 5, 0],
	ChunkTemplate.Zone.C: [0, 10, 40, 40, 10],
	ChunkTemplate.Zone.D: [0, 0, 10, 45, 45],
}


static func all_relics() -> Array[RelicDef]:
	return [
		RelicDef.new("usb_stick", "USB stick", 1, "256 MB. The label says \"BACKUP FINAL 2\".", "SpareO2Canister"),
		RelicDef.new("burned_cd", "Burned CD", 1, "\"Road Trip Mix\" in marker. Track 7 is scratched out.", "ReverseGear"),
		RelicDef.new("wired_earbuds", "Wired earbuds", 1, "Tangled. They were tangled before the flood, too.", "ChargePick"),
		RelicDef.new("flip_phone", "Flip phone", 2, "One bar of signal. One bar of pride.", "Ping"),
		RelicDef.new("digital_camera", "Digital camera", 2, "4 megapixels. The last photo is a thumb.", "ThermalSiphon"),
		RelicDef.new("game_boy_advance", "Game Boy Advance", 2, "The save file holds 99 of everything. Someone had time.", "EmergencyOverclock"),
		RelicDef.new("ipod", "iPod", 3, "The click wheel still clicks. The playlist is \"Do Not Shuffle\".", "ConveyorClutch"),
		RelicDef.new("camcorder", "Camcorder", 3, "A birthday on tape. The dog gets the cake in the end.", "LoadedDice"),
		RelicDef.new("netbook", "Netbook", 3, "A ten-inch screen. Built for email and patience.", "LiftBag"),
		RelicDef.new("games_console", "Games console", 4, "Two controllers. Somebody was always player two.", "MagneticGrapple"),
		RelicDef.new("external_hdd", "External hard drive", 4, "500 GB of a folder named \"Misc\". It weighs less than it holds.", "BallastBalloon"),
		RelicDef.new("gps_unit", "GPS unit", 4, "Last route: \"Turn around when possible.\" Good advice, late.", "Ping"),
		RelicDef.new("weather_logger", "Weather-station logger", 5, "Ten years of wind and rain, one line per hour. It saw this coming.", "HydroAnchor"),
		RelicDef.new("seed_vault", "Seed-vault drive", 5, "An index of every seed in the vault. A spare for the whole world.", "SpareO2Canister"),
		RelicDef.new("tape_archive", "Tape archive", 5, "Climate records on magnetic tape. Heavy. Worth it. Be kind, rewind.", "ReverseGear"),
	]


static func of_tier(tier: int) -> Array[RelicDef]:
	var found: Array[RelicDef] = []
	for relic in all_relics():
		if relic.tier == tier:
			found.append(relic)
	return found


## Rolls a tier 1-5 from the zone odds table with `rng`.
static func roll_tier(zone: int, rng: RandomNumberGenerator) -> int:
	var odds: Array = ZONE_ODDS[zone]
	var roll := rng.randi_range(1, 100)
	var cumulative := 0
	for index in odds.size():
		cumulative += int(odds[index])
		if roll <= cumulative:
			return index + 1
	return 5


static func pick_def(tier: int, rng: RandomNumberGenerator) -> RelicDef:
	var pool := of_tier(tier)
	return pool[rng.randi_range(0, pool.size() - 1)]


## Rolls tier (from zone), identity and points. Same seed path always matches.
static func roll_treasure(zone: int, rng: RandomNumberGenerator) -> Treasure:
	var tier := roll_tier(zone, rng)
	var def := pick_def(tier, rng)
	var range_: Vector2i = Treasure.POINT_RANGES[tier]
	var treasure := Treasure.of_dots(tier, rng.randi_range(range_.x, range_.y))
	treasure.relic_id = def.id
	treasure.relic_name = def.display_name
	treasure.affinity = def.affinity
	return treasure
