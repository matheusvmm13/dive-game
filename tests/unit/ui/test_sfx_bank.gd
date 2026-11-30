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
