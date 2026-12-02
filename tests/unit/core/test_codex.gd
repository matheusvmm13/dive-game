extends GutTest


func test_req_codex_001_codex_has_twenty_lore_entries():
	var codex := Codex.new()
	assert_eq(codex.entry_count(), 20)
	assert_eq(codex.found_relics.size(), 15)
	assert_eq(codex.found_strata.size(), 5)
	assert_eq(RelicTable.all_relics().size(), 15)
	for relic in RelicTable.all_relics():
		assert_false(relic.flavor.is_empty(), relic.id)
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
