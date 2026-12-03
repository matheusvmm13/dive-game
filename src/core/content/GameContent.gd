class_name GameContent
extends RefCounted

## Plain records built by ContentLoader. Core never loads a Resource.

class CardInfo:
	var id: StringName
	var display_name: String
	var level_one_text: String
	var level_two_text: String
	var tooltip: String
	var default_slot: int


class ToolInfo:
	var id: StringName
	var display_name: String
	var type: StringName
	var tier: StringName
	var effect_text: String
	var number: int
	var unlocked_at_start: bool
	var tooltip: String


class RelicInfo:
	var id: StringName
	var number: int
	var display_name: String
	var tier: int
	var flavor_line: String
	var affinity_tool: StringName
	var climate_record: bool


class TileInfo:
	var id: StringName
	var display_name: String
	var strata: PackedInt32Array
	var badge_shape: StringName
	var badge_colour: Color
	var caption: String
	var tooltip: String
	var atlas_coords: Vector2i


class ChunkInfo:
	var id: StringName
	var title: String
	var zone: StringName
	var tag: StringName
	var height: int
	var parts: PackedStringArray


class StratumInfo:
	var index: int
	var id: StringName
	var display_name: String
	var depth: int
	var dives: int
	var start_quota: int
	var careful_bot_target: float
	var story_beat: String
	var signature_hazard: StringName


class TierInfo:
	var tier: int
	var points_min: int
	var points_max: int
	var badge_shape: StringName
	var badge_colour: Color
	var numeral: String


class ZoneInfo:
	var zone: StringName
	var depth_from: int
	var depth_to: int
	var tier_weights: PackedFloat32Array


var cards: Dictionary = {}
var tools: Dictionary = {}
var relics: Dictionary = {}
var tiles: Dictionary = {}
var chunks: Dictionary = {}
var strata: Dictionary = {}
var tiers: Array[TierInfo] = []
var zones: Array[ZoneInfo] = []
var max_o2: int
var backpack_slots: int
var power_cell_cap: int
var tool_hand: int
var belt_size: int
var default_belt: Array[StringName] = []


func card(id: StringName) -> CardInfo:
	return cards.get(id)


func tool(id: StringName) -> ToolInfo:
	return tools.get(id)


func relic(id: StringName) -> RelicInfo:
	return relics.get(id)


func tile(id: StringName) -> TileInfo:
	return tiles.get(id)


func chunk(id: StringName) -> ChunkInfo:
	return chunks.get(id)


func stratum(id: StringName) -> StratumInfo:
	return strata.get(id)
