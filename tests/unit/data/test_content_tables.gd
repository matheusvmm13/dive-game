extends GutTest


func test_tiles_chunks_strata_and_zone_odds_match_the_gdd() -> void:
	var content := ContentFactory.real()
	assert_eq(content.tiles.size(), 12)
	assert_eq(content.chunks.size(), 12)
	assert_eq(content.strata.size(), 5)
	assert_eq(content.zones.size(), 4)
	var sand: GameContent.TileInfo = content.tile(&"empty_sand")
	assert_eq(sand.atlas_coords, Vector2i(0, 0))
	var silt: GameContent.TileInfo = content.tile(&"silt_cloud")
	assert_eq(silt.strata, PackedInt32Array([2, 5]))
	var fork: GameContent.ChunkInfo = content.chunk(&"B_FORK_01")
	assert_eq(fork.parts[0], "...|232")
	assert_eq(fork.height, 3)
	var streets: GameContent.StratumInfo = content.stratum(&"streets")
	assert_eq(streets.depth, 14)
	assert_eq(streets.start_quota, 26)
	assert_eq(streets.signature_hazard, &"silt_cloud")
	for zone in content.zones:
		var sum := 0.0
		assert_eq(zone.tier_weights.size(), 5)
		for weight in zone.tier_weights:
			sum += weight
		assert_almost_eq(sum, 1.0, 0.001, String(zone.zone))
	assert_eq(Treasure.points_for(1), Vector2i(2, 3))
	assert_eq(Treasure.points_for(5), Vector2i(18, 24))
