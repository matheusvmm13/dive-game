extends GutTest


func test_req_codex_005_vault_win_plays_climate_sequence():
	var profile := ProfileData.fresh()
	var five: Array = []
	for relic in RelicSource.all_relics():
		if relic.tier == 5:
			five.append(relic.id)
	assert_eq(five.size(), 3)
	ArchivePicks.note_types(profile, five.slice(0, 2))
	assert_false(RunEndModel.from_profile(profile, true).climate_sequence)
	ArchivePicks.note_types(profile, [five[2]])
	assert_true(ArchivePicks.climate_ready(profile))
	assert_false(RunEndModel.from_profile(profile, false).climate_sequence)
	var shown := RunEndModel.from_profile(profile, true)
	assert_true(shown.won)
	assert_true(shown.climate_sequence)
	assert_eq(shown.picks_unspent, profile.archive_picks_unspent)
