extends GutTest

func _report(legal: bool = true) -> TurnReport:
	var report := TurnReport.new()
	report.legal = legal
	return report


func test_req_art_008_turn_result_maps_to_states() -> void:
	var cues: Array[int] = [FeedbackCues.SHIFT, FeedbackCues.MOVE]
	assert_eq(CharacterMotion.after_states(_report(), cues, true, &"empty_sand"), [CharacterMotion.LAND] as Array[StringName])
	cues = [FeedbackCues.GADGET]
	assert_eq(CharacterMotion.after_states(_report(), cues, false, &"empty_sand"), [CharacterMotion.TOOL] as Array[StringName])
	cues = [FeedbackCues.BLACKOUT]
	assert_eq(CharacterMotion.after_states(_report(), cues, true, &"toxic_pocket"),
		[CharacterMotion.LAND, CharacterMotion.HURT, CharacterMotion.DROWN] as Array[StringName])
	cues = [FeedbackCues.EXTRACT]
	assert_true(CharacterMotion.after_states(_report(), cues, false, &"empty_sand").has(CharacterMotion.SPIN))
	cues = [FeedbackCues.GRAB]
	assert_true(CharacterMotion.after_states(_report(), cues, false, &"empty_sand").has(CharacterMotion.COLLECT))
	assert_true(CharacterMotion.after_states(_report(), [] as Array[int], true, &"coral").has(CharacterMotion.SMASH))
	assert_true(CharacterMotion.after_states(_report(false), [FeedbackCues.DENIED] as Array[int], false, &"").is_empty())


func test_travel_kind_and_arc() -> void:
	assert_eq(CharacterMotion.travel_kind(1, true), CharacterMotion.Travel.HOP)
	assert_eq(CharacterMotion.travel_kind(3, true), CharacterMotion.Travel.DIVE)
	assert_eq(CharacterMotion.travel_kind(0, false), CharacterMotion.Travel.NONE)
	assert_almost_eq(CharacterMotion.arc_height(10.0), 24.0, 0.001)
	assert_almost_eq(CharacterMotion.arc_height(200.0), 80.0, 0.001)
	assert_almost_eq(CharacterMotion.travel_seconds(CharacterMotion.Travel.DIVE, 3), 0.9, 0.001)
	assert_eq(CharacterMotion.burst_strength(9), 4)


func test_every_state_has_frames() -> void:
	var frames: SpriteFrames = load("res://src/ui/theme/CharacterFrames.tres")
	for state in CharacterMotion.STATES:
		assert_true(frames.has_animation(state), "frames for %s" % state)
