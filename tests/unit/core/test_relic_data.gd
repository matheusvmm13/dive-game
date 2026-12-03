extends GutTest


func test_req_relic_001_fifteen_relics_three_per_tier() -> void:
	var content := ContentFactory.real()
	assert_eq(ContentLoader.last_error, "")
	assert_eq(content.relics.size(), 15)
	assert_eq(content.tools.size(), 12)
	var counts := {}
	var climate := 0
	for id in content.relics:
		var relic: GameContent.RelicInfo = content.relic(id)
		counts[relic.tier] = int(counts.get(relic.tier, 0)) + 1
		assert_not_null(content.tool(relic.affinity_tool), relic.id)
		if relic.climate_record:
			climate += 1
	for tier in range(1, 6):
		assert_eq(int(counts[tier]), 3, "tier %d" % tier)
	assert_eq(climate, 3)
	var starters := 0
	for id in content.tools:
		var tool: GameContent.ToolInfo = content.tool(id)
		if tool.unlocked_at_start:
			starters += 1
	assert_eq(starters, 3)
