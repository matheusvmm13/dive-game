extends GutTest


func test_req_save_001_autosave_at_each_save_point():
	var directory := _temp_dir()
	var session := GameSession.new(7)
	session.use_save_dir(directory)
	var dive_start := _read(directory)
	assert_eq(int(dive_start["version"]), 1)
	assert_eq(dive_start["point"], "dive_start")
	assert_eq(int(dive_start["seed"]), 7)
	assert_eq(int(dive_start["dives_used"]), 1)
	assert_eq(int(dive_start["o2"]), RunState.BASE_MAX_O2 - 1)
	assert_eq(int(dive_start["depth"]), 0)
	assert_false(FileAccess.file_exists(directory.path_join("run.json.tmp")))

	_surface_with_relic(session)
	var bench: Dictionary = _read(directory)
	assert_eq(bench["point"], "bench")
	assert_eq(bench["bench"]["relics"].size(), 1)
	assert_eq(bench["bench"]["relics"][0]["relic_id"], "usb_stick")

	assert_true(session.bank_relic(0))
	assert_true(session.confirm_workbench())
	var confirmed: Dictionary = _read(directory)
	assert_eq(confirmed["point"], "dive_start")
	assert_eq(confirmed["previous_point"], "bench_confirm")
	assert_eq(int(confirmed["stratum_ap"]), 2)
	assert_eq(int(confirmed["dives_used"]), 2)

	session.run.state.level.quota = session.run.state.archive_points
	session.resolver().extracted = true
	session.finish_dive_if_over()
	var ended: Dictionary = _read(directory)
	assert_eq(ended["point"], "stratum_end")
	assert_false(bool(ended["run_over"]))
	assert_true(FileAccess.file_exists(directory.path_join("run.json")))

	var quit_dir := _temp_dir()
	var quitting := GameSession.new(11)
	quitting.use_save_dir(quit_dir)
	var before: Dictionary = _read(quit_dir)
	_commit_slot(quitting, 2)
	_commit_slot(quitting, 1)
	_commit_slot(quitting, 1)
	assert_eq(quitting.resolver().turn_number, 3)
	assert_true(quitting.quit_dive())
	var quit: Dictionary = _read(quit_dir)
	assert_eq(quit["point"], "quit")
	assert_eq(int(quit["turn_number"]), 0)
	assert_eq(int(quit["o2"]), int(before["o2"]))
	assert_eq(str(quit["rng_state"]), str(before["rng_state"]))
	assert_eq(JSON.stringify(quit["trench"]), JSON.stringify(before["trench"]))
	assert_eq(quitting.resolver().turn_number, 3, "quitting writes the snapshot and leaves the live dive")


func test_req_save_002_continue_restores_dive_start():
	var directory := _temp_dir()
	var session := GameSession.new(7)
	session.use_save_dir(directory)
	var start: Dictionary = _read(directory)
	_commit_slot(session, 2)
	_commit_slot(session, 1)
	_commit_slot(session, 1)
	assert_eq(session.resolver().turn_number, 3)
	assert_true(session.quit_dive())

	var resumed := GameSession.new(1)
	resumed.use_save_dir(directory, false)
	assert_true(resumed.load_run())
	assert_eq(resumed.seed_value, 7)
	assert_eq(resumed.resolver().depth, int(start["depth"]))
	assert_eq(resumed.resolver().o2, int(start["o2"]))
	assert_eq(resumed.resolver().turn_number, 0)
	assert_eq(str(resumed.run.state.rng.state), str(start["rng_state"]))
	assert_eq(_signature(resumed.run.trench), _signature(GameSession.new(7).run.trench))

	var fresh := GameSession.new(7)
	_commit_slot(resumed, 2)
	_commit_slot(fresh, 2)
	assert_eq(resumed.resolver().depth, fresh.resolver().depth)
	assert_eq(resumed.resolver().o2, fresh.resolver().o2)
	assert_eq(str(resumed.run.state.rng.state), str(fresh.run.state.rng.state))
	assert_eq(_signature(resumed.run.trench), _signature(fresh.run.trench))


func test_req_save_003_run_save_deleted_at_run_end():
	var directory := _temp_dir()
	var session := GameSession.new(3)
	session.use_save_dir(directory)
	assert_true(FileAccess.file_exists(directory.path_join("run.json")))
	session.run.state.dive_number = session.run.state.level.dives
	session.resolver().blacked_out = true
	session.finish_dive_if_over()
	assert_true(session.run.run_over)
	assert_false(session.run.run_won)
	assert_eq(session.screen, RunSession.SCREEN_RESULT)
	assert_false(FileAccess.file_exists(directory.path_join("run.json")))


func _surface_with_relic(session: RunSession) -> void:
	var relic := Treasure.of_dots(1, 2)
	relic.relic_id = "usb_stick"
	session.resolver().carried.append(relic)
	session.resolver().extracted = true
	session.finish_dive_if_over()


func _commit_slot(session: RunSession, slot: int) -> void:
	assert_null(session.tap_card(slot))
	var report := session.tap_card(slot)
	assert_not_null(report)
	assert_true(report.legal, report.reason if report != null else "")


func _read(directory: String) -> Dictionary:
	var loaded := SaveStore.new(directory).read_document("run")
	assert_true(loaded["ok"], loaded["error"])
	return loaded["data"]


func _signature(graph: TrenchGraph) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for placed in graph.placements():
		var tile: TrenchTile = placed.tile
		var relic := ""
		var dots := 0
		var points := 0
		if not tile.treasures.is_empty():
			relic = tile.treasures[0].relic_id
			dots = tile.treasures[0].dots
			points = tile.treasures[0].points
		parts.append("%s:%d:%d:%d:%d:%s:%s:%s:%s:%s" % [
			relic, dots, points, tile.current_dir, placed.lane,
			tile.revealed, tile.has_silt_cloud, tile.has_cable_snag,
			tile.has_toxic_pocket, tile.has_coral,
		])
	return "\n".join(parts)


func _temp_dir() -> String:
	var path := OS.get_temp_dir().path_join("noi-run-save-%d-%d" % [Time.get_ticks_usec(), randi()])
	DirAccess.make_dir_recursive_absolute(path)
	return path
