class_name ContentLoader
extends RefCounted

## Loads catalog.tres into GameContent. A bad file is an error, not a fallback.

static var last_error: String = ""


static func _static_init() -> void:
	load_catalog("res://assets/data/catalog.tres")


## A global class loads, and this static init runs, only when some script names
## ContentLoader. Presenters and the session call this before they read rules
## that come from the catalog.
static func ensure() -> void:
	if RelicSource.content == null:
		load_catalog("res://assets/data/catalog.tres")


static func load_catalog(path: String) -> GameContent:
	last_error = ""
	if not ResourceLoader.exists(path):
		return _fail("missing catalog %s" % path)
	var loaded: Resource = load(path)
	if loaded == null or not loaded is ContentCatalog:
		return _fail("catalog is not ContentCatalog: %s" % path)
	var catalog: ContentCatalog = loaded
	var error := _validate(catalog)
	if error != "":
		return _fail(error)
	return _build(catalog, path)


static func _fail(message: String) -> GameContent:
	last_error = message
	return null


static func _validate(catalog: ContentCatalog) -> String:
	var seen: Dictionary = {}
	for card in catalog.cards:
		if card == null or card.id == &"":
			return "card is missing an id"
		if seen.has(card.id):
			return "duplicate id %s" % card.id
		seen[card.id] = true
	if catalog.tiers == null or catalog.tiers.tiers.size() != 5:
		return "tiers must be 5 rows"
	var tier_seen: Dictionary = {}
	for row in catalog.tiers.tiers:
		if row.tier < 1 or row.tier > 5:
			return "tier number %d is outside 1-5" % row.tier
		if row.points_min > row.points_max:
			return "tier %d points are reversed" % row.tier
		if tier_seen.has(row.tier):
			return "duplicate tier %d" % row.tier
		tier_seen[row.tier] = true
	if catalog.start_values == null:
		return "start values are missing"
	var start := catalog.start_values
	if start.max_o2 <= 0 or start.belt_size <= 0 or start.default_belt.size() != start.belt_size:
		return "start values do not match the belt"
	for tool in catalog.tools:
		if tool == null or tool.id == &"":
			return "tool is missing an id"
		if seen.has(tool.id):
			return "duplicate id %s" % tool.id
		seen[tool.id] = true
	var tool_ids: Dictionary = {}
	for tool in catalog.tools:
		tool_ids[tool.id] = true
	var used: Dictionary = {}
	for relic in catalog.relics:
		if relic == null or relic.id == &"":
			return "relic is missing an id"
		if seen.has(relic.id):
			return "duplicate id %s" % relic.id
		seen[relic.id] = true
		if not tool_ids.has(relic.affinity_tool):
			return "affinity %s is not a tool" % relic.affinity_tool
		used[relic.affinity_tool] = true
	if catalog.tools.size() == 12:
		for tool in catalog.tools:
			if not used.has(tool.id):
				return "tool %s is not an affinity" % tool.id
	if catalog.zone_odds != null:
		for zone in catalog.zone_odds.zones:
			if zone.tier_weights.size() != 5:
				return "zone %s needs 5 weights" % zone.zone
			var sum := 0.0
			for weight in zone.tier_weights:
				sum += weight
			if absf(sum - 1.0) > 0.001:
				return "zone %s odds sum to %s" % [zone.zone, sum]
	return ""


static func _build(catalog: ContentCatalog, path: String) -> GameContent:
	var content := GameContent.new()
	for card in catalog.cards:
		var info := GameContent.CardInfo.new()
		info.id = card.id
		info.display_name = card.display_name
		info.level_one_text = card.level_one_text
		info.level_two_text = card.level_two_text
		info.tooltip = card.tooltip
		info.default_slot = card.default_slot
		content.cards[card.id] = info
	for tool in catalog.tools:
		var info := GameContent.ToolInfo.new()
		info.id = tool.id
		info.display_name = tool.display_name
		info.type = tool.type
		info.tier = tool.tier
		info.effect_text = tool.effect_text
		info.number = tool.number
		info.unlocked_at_start = tool.unlocked_at_start
		info.tooltip = tool.tooltip
		content.tools[tool.id] = info
	for relic in catalog.relics:
		var info := GameContent.RelicInfo.new()
		info.id = relic.id
		info.number = relic.number
		info.display_name = relic.display_name
		info.tier = relic.tier
		info.flavor_line = relic.flavor_line
		info.affinity_tool = relic.affinity_tool
		info.climate_record = relic.climate_record
		content.relics[relic.id] = info
	for tile in catalog.tiles:
		var info := GameContent.TileInfo.new()
		info.id = tile.id
		info.display_name = tile.display_name
		info.strata = tile.strata
		info.badge_shape = tile.badge_shape
		info.badge_colour = tile.badge_colour
		info.caption = tile.caption
		info.tooltip = tile.tooltip
		info.atlas_coords = tile.atlas_coords
		content.tiles[tile.id] = info
	for chunk in catalog.chunks:
		var info := GameContent.ChunkInfo.new()
		info.id = chunk.id
		info.title = chunk.title
		info.zone = chunk.zone
		info.tag = chunk.tag
		info.height = chunk.height
		info.parts = chunk.parts
		content.chunks[chunk.id] = info
	for stratum in catalog.strata:
		var info := GameContent.StratumInfo.new()
		info.index = stratum.index
		info.id = stratum.id
		info.display_name = stratum.display_name
		info.depth = stratum.depth
		info.dives = stratum.dives
		info.start_quota = stratum.start_quota
		info.careful_bot_target = stratum.careful_bot_target
		info.story_beat = stratum.story_beat
		info.signature_hazard = stratum.signature_hazard
		content.strata[stratum.id] = info
	for row in catalog.tiers.tiers:
		var info := GameContent.TierInfo.new()
		info.tier = row.tier
		info.points_min = row.points_min
		info.points_max = row.points_max
		info.badge_shape = row.badge_shape
		info.badge_colour = row.badge_colour
		info.numeral = row.numeral
		content.tiers.append(info)
	content.tiers.sort_custom(func(a: GameContent.TierInfo, b: GameContent.TierInfo) -> bool: return a.tier < b.tier)
	if catalog.zone_odds != null:
		for zone in catalog.zone_odds.zones:
			var info := GameContent.ZoneInfo.new()
			info.zone = zone.zone
			info.depth_from = zone.depth_from
			info.depth_to = zone.depth_to
			info.tier_weights = zone.tier_weights
			content.zones.append(info)
	var start := catalog.start_values
	content.max_o2 = start.max_o2
	content.backpack_slots = start.backpack_slots
	content.power_cell_cap = start.power_cell_cap
	content.tool_hand = start.tool_hand
	content.belt_size = start.belt_size
	content.default_belt = start.default_belt.duplicate()
	if path == "res://assets/data/catalog.tres":
		RelicSource.bind(content)
	return content
