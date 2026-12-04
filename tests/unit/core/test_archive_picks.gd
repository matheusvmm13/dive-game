extends GutTest


func test_req_codex_006_archive_picks_from_types_clears():
	var ids := _ids()
	var profile := ProfileData.fresh()
	assert_eq(ArchivePicks.note_types(profile, ids.slice(0, 3)), 1)
	assert_eq(profile.archive_picks_unspent, 1)
	assert_eq(profile.relic_types_carry, 1)
	assert_eq(ArchivePicks.note_types(profile, [ids[3]]), 1)
	assert_eq(profile.relic_types_carry, 0)
	assert_eq(profile.archive_picks_unspent, 2)
	assert_eq(ArchivePicks.note_types(profile, ids.slice(0, 4)), 0, "a type already found earns nothing")

	var full := ProfileData.fresh()
	assert_eq(ArchivePicks.note_types(full, ids), 7)
	assert_eq(full.relic_types_carry, 1)
	assert_eq(ArchivePicks.note_clear(full, 3), 1)
	assert_eq(ArchivePicks.note_clear(full, 3), 0)
	assert_eq(ArchivePicks.note_clear(full, 5), 1)
	assert_eq(ArchivePicks.note_clear(full, 5), 0)
	assert_eq(ArchivePicks.note_clear(full, 4), 0)
	assert_eq(full.archive_picks_unspent, 9)


func test_req_codex_007_pick_unlocks_tool_next_run():
	var ids := _ids()
	var profile := ProfileData.fresh()
	assert_eq(ArchivePicks.note_types(profile, ids.slice(0, 2)), 1)
	var run := RunState.new()
	run.archive_points = 12
	assert_false(profile.unlocked_tools.has(Tools.PING))
	assert_true(ArchivePicks.spend(profile, Tools.PING))
	assert_eq(run.archive_points, 12)
	assert_true(profile.unlocked_tools.has(Tools.PING))
	assert_eq(profile.archive_picks_unspent, 0)
	assert_false(ArchivePicks.spend(profile, Tools.LIFT_BAG))
	assert_false(profile.unlocked_tools.has(Tools.LIFT_BAG))

	assert_eq(ArchivePicks.note_types(profile, ids.slice(2, 4)), 1)
	assert_eq(profile.archive_picks_unspent, 1)
	var directory := OS.get_temp_dir().path_join("noi-picks-%d" % Time.get_ticks_usec())
	var store := SaveStore.new(directory)
	assert_true(ProfileSave.save(store, profile))
	var loaded: ProfileData = ProfileSave.load(store)["profile"]
	assert_eq(loaded.archive_picks_unspent, 1)
	assert_true(loaded.unlocked_tools.has(Tools.PING))
	assert_false(loaded.unlocked_tools.has(Tools.LIFT_BAG))


func _ids() -> Array:
	var ids: Array = []
	for relic in RelicSource.all_relics():
		ids.append(relic.id)
	return ids
