extends GutTest


func test_req_codex_001_codex_has_twenty_lore_entries():
	var codex := Codex.new()
	assert_eq(codex.entry_count(), 20)
	assert_eq(codex.found_relics.size(), 15)
	assert_eq(codex.found_strata.size(), 5)
	assert_eq(RelicSource.all_relics().size(), 15)
	for relic in RelicSource.all_relics():
		assert_false(relic.flavor_line.is_empty(), relic.id)
		assert_false(codex.found_relics[relic.id])
	for row in StratumTable.all():
		assert_false(row.story_beat.is_empty(), row.stratum_name)
		assert_false(codex.found_strata[Codex.stratum_id(row.index)])


func test_req_codex_002_relic_entry_unlocks_on_first_bench():
	var codex := Codex.new()
	codex.note_bench("usb_stick")
	assert_true(codex.found_relics["usb_stick"])
	assert_true(codex.new_relics["usb_stick"])
	codex.note_bench("usb_stick")
	assert_true(codex.new_relics["usb_stick"], "NEW stays until a screen clears it")
	assert_false(codex.found_relics["ipod"])
	var run := RunState.new()
	var relic := Treasure.of_dots(1, 2)
	relic.relic_id = "burned_cd"
	SortingBench.new([relic] as Array[Treasure], run, ToolDeck.new(1))
	assert_true(run.codex.found_relics["burned_cd"])
	assert_true(run.codex.new_relics["burned_cd"])


func test_req_codex_003_stratum_entry_unlocks_on_first_dive():
	var loop := RunLoop.new(TrenchGraph.new(), StratumTable.at(2), 4)
	loop.state.run_seed = 4
	loop.state.stratum_index = 2
	assert_false(loop.state.codex.found_strata["streets"])
	assert_true(loop.begin_dive())
	assert_true(loop.state.codex.found_strata["streets"])
	assert_true(loop.state.codex.new_strata["streets"])
	assert_false(loop.state.codex.found_strata["shallows"])


func test_req_codex_004_codex_persists_across_runs():
	var directory := OS.get_temp_dir().path_join("noi-codex-%d" % Time.get_ticks_usec())
	var store := SaveStore.new(directory)
	var profile := ProfileData.fresh()
	profile.codex_relics["burned_cd"] = {"found": true, "new": true}
	profile.codex_strata["vault"] = {"found": true, "new": true}
	assert_true(ProfileSave.save(store, profile))
	var loaded: ProfileData = ProfileSave.load(SaveStore.new(directory))["profile"]
	var next_run := Codex.new()
	loaded.apply_to_codex(next_run)
	assert_true(next_run.found_relics["burned_cd"])
	assert_true(next_run.new_relics["burned_cd"])
	assert_false(next_run.found_relics["ipod"])
	assert_true(next_run.found_strata["vault"])
	assert_true(next_run.new_strata["vault"])
	assert_false(next_run.found_strata["shallows"])
