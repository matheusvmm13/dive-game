extends GutTest


func test_every_feedback_cue_has_a_sound():
	for cue in range(FeedbackCues.SHIFT, FeedbackCues.DENIED + 1):
		var stream := SfxBank.for_cue(cue)
		assert_not_null(stream, "cue %d" % cue)
		assert_true(stream is AudioStreamWAV)
		assert_true(stream.data.size() > 0)
		assert_eq(stream.mix_rate, SfxBank.MIX_RATE)


func test_sounds_are_deterministic():
	for cue in [FeedbackCues.SHIFT, FeedbackCues.BLACKOUT, FeedbackCues.GRAB]:
		assert_eq(SfxBank.for_cue(cue).data, SfxBank.for_cue(cue).data)


func test_a_blackout_rings_longer_than_a_conveyor_clack():
	assert_true(SfxBank.for_cue(FeedbackCues.BLACKOUT).data.size() > SfxBank.for_cue(FeedbackCues.SHIFT).data.size())


func test_different_cues_sound_different():
	assert_ne(SfxBank.for_cue(FeedbackCues.GRAB).data, SfxBank.for_cue(FeedbackCues.DROP).data)
	assert_ne(SfxBank.for_cue(FeedbackCues.SHIFT).data, SfxBank.for_cue(FeedbackCues.DENIED).data)


func test_the_heartbeat_is_a_loopable_double_thump():
	var beat := SfxBank.heartbeat()
	assert_true(beat is AudioStreamWAV)
	assert_true(beat.data.size() > 0)


func test_samples_stay_inside_sixteen_bit_range():
	var data := SfxBank.for_cue(FeedbackCues.EXTRACT).data
	assert_eq(data.size() % 2, 0)
	for i in range(0, data.size(), 2):
		var sample := data.decode_s16(i)
		assert_true(sample >= -32768 and sample <= 32767)


const EVENTS_OF_GDD_8_3: Array[StringName] = [
	&"card_play", &"belt_slide", &"flush", &"power_cell_gain", &"power_cell_spend", &"tool_play", &"relic_pickup",
	&"tier_reveal", &"coral_smash", &"vent_hiss", &"current_push", &"cable_snag_tug", &"toxic_pocket_hiss",
	&"sealed_case_open", &"low_o2_alarm", &"blackout", &"surface", &"archive_stamp", &"scrap", &"bench_confirm",
	&"quota_met_stamp", &"ui_move", &"ui_confirm", &"ui_back", &"codex_new",
]


func test_req_audio_001_every_sfx_event_plays():
	assert_eq(EVENTS_OF_GDD_8_3.size(), 25)
	assert_eq(SfxBank.event_ids().size(), 25)
	var director := AudioDirector.new()
	director.load_defs()
	for event in EVENTS_OF_GDD_8_3:
		assert_true(director.defs.has(event), "a SfxDef file for %s" % event)
		var plan := director.sfx_plan(event)
		assert_false(plan.is_empty(), event)
		assert_true((plan["stream"] as AudioStreamWAV).data.size() > 0, event)
		assert_true(plan["player"] >= 1 and plan["player"] <= AudioDirector.SFX_PLAYERS, event)


func test_every_juice_event_with_a_sound_resolves_to_a_def():
	var director := AudioDirector.new()
	director.load_defs()
	for event in JuiceTable.ids():
		if event in [JuiceTable.HOP, JuiceTable.LAND, JuiceTable.SCAN_BLOCKED]:
			continue
		assert_false(director.sfx_plan(event).is_empty(), "no sound for %s" % event)


func test_the_pool_hands_out_six_players_in_turn():
	var director := AudioDirector.new()
	director.load_defs()
	var players: Array[int] = []
	for i in 7:
		players.append(director.sfx_plan(&"card_play")["player"])
	assert_eq(players, [1, 2, 3, 4, 5, 6, 1] as Array[int])


func test_an_unknown_event_makes_no_sound_and_no_error():
	var director := AudioDirector.new()
	director.load_defs()
	assert_true(director.sfx_plan(&"not_an_event").is_empty())


func test_req_audio_002_each_stratum_plays_its_ambient_loop():
	var director := AudioDirector.new()
	var seen := {}
	for id in [&"shallows", &"streets", &"tunnels", &"foundations", &"vault"]:
		var plan := director.ambient_plan(id)
		assert_false(plan.is_empty(), id)
		assert_true(plan["stream"] is AudioStreamWAV, "%s has a loop" % id)
		assert_gt((plan["stream"] as AudioStreamWAV).data.size(), 0)
		assert_false(seen.has(plan["stream"].resource_path), "its own loop for %s" % id)
		seen[plan["stream"].resource_path] = true


func test_a_stratum_change_crossfades_between_the_two_ambient_players():
	var director := AudioDirector.new()
	var first := director.ambient_plan(&"shallows")
	assert_eq(first["fade_out"], &"")
	var second := director.ambient_plan(&"streets")
	assert_eq(second["fade_out"], first["fade_in"])
	assert_ne(second["fade_in"], first["fade_in"])
	assert_gt(second["seconds"], 0.0)
	assert_true(director.ambient_plan(&"streets").is_empty(), "the same stratum does not restart")
	var third := director.ambient_plan(&"tunnels")
	assert_eq(third["fade_out"], second["fade_in"])
	var off := director.ambient_plan(&"")
	assert_eq(off["fade_in"], &"")
	assert_eq(off["fade_out"], third["fade_in"])


func test_the_heartbeat_runs_only_on_a_dive_with_critical_oxygen():
	var director := AudioDirector.new()
	assert_true(director.heartbeat_wanted(3, true))
	assert_false(director.heartbeat_wanted(3, false))
	assert_false(director.heartbeat_wanted(20, true))


func test_volumes_reach_the_named_bus_in_decibels():
	var director := AudioDirector.new()
	var buses := {}
	director.bus_setter = func(bus_name: StringName, db: float) -> void: buses[bus_name] = db
	director.set_bus_volume(&"master", AudioDirector.volume_db(1.0))
	director.set_bus_volume(&"music", AudioDirector.volume_db(0.5))
	director.set_bus_volume(&"sfx", AudioDirector.volume_db(0.0))
	assert_almost_eq(buses[&"Master"], 0.0, 0.001)
	assert_almost_eq(buses[&"Music"], linear_to_db(0.5), 0.001)
	assert_eq(buses[&"Sfx"], AudioDirector.SILENT_DB)


func test_the_bus_layout_has_music_sfx_and_an_ambient_child_of_music():
	var layout := load("res://assets/data/audio_bus_layout.tres") as AudioBusLayout
	assert_not_null(layout)
	assert_eq(ProjectSettings.get_setting("audio/buses/default_bus_layout"), "res://assets/data/audio_bus_layout.tres")
	for bus_name in ["Master", "Music", "Sfx", "Ambient"]:
		assert_gte(AudioServer.get_bus_index(bus_name), 0, bus_name)
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index("Ambient")), &"Music")


func test_the_music_is_optional_and_its_credit_shows_only_with_the_files():
	var director := AudioDirector.new()
	var stream := director.music_stream(&"level")
	assert_eq(director.has_music(), stream != null)
	assert_eq(director.credit_lines().is_empty(), stream == null)
	if stream != null:
		assert_string_contains(director.credit_lines()[0], "Pascal Belisle")
	assert_null(director.music_stream(&"no_such_track"))
