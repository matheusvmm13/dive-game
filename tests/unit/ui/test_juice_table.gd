extends GutTest

## ART_BIBLE 12 and 4.6 as data: every event has a row, the light steps follow the rules.

func test_req_art_011_every_event_has_a_row() -> void:
	assert_eq(JuiceTable.ids().size(), 27, "the table of ART_BIBLE 12 has 27 events")
	for event in JuiceTable.ids():
		var row := JuiceTable.row(event)
		assert_true(row.has("motion") and row.has("particles") and row.has("shake") and row.has("screen"), String(event))
		assert_ne(String(row["motion"]), "", String(event))


func test_landing_shake_grows_with_the_drop_and_starts_at_two_rows() -> void:
	assert_eq(JuiceTable.shake_px(JuiceTable.LAND, 1), 0.0)
	assert_eq(JuiceTable.shake_px(JuiceTable.LAND, 2), 1.0)
	assert_eq(JuiceTable.shake_px(JuiceTable.LAND, 4), 3.0)
	assert_eq(JuiceTable.shake_px(JuiceTable.CORAL_SMASH), 2.0)
	assert_eq(JuiceTable.shake_px(JuiceTable.BLACKOUT), 3.0)


func test_an_illegal_turn_raises_no_event() -> void:
	assert_eq(JuiceTable.events_for(TurnReport.illegal("", null), [] as Array[int], null, 0, &"", 0).size(), 0)


func test_req_art_012_the_dim_follows_each_third_of_the_trench() -> void:
	assert_eq(LightSteps.dim_step(0, 12), 1)
	assert_eq(LightSteps.dim_step(3, 12), 1)
	assert_eq(LightSteps.dim_step(4, 12), 2)
	assert_eq(LightSteps.dim_step(8, 12), 3)
	assert_eq(LightSteps.dim_step(12, 12), 3)


func test_req_art_012_tunnel_vision_steps_in_as_the_air_falls() -> void:
	assert_eq(LightSteps.tunnel_step(24, 25, 1), 0)
	assert_eq(LightSteps.tunnel_step(13, 25, 1), 0)
	assert_eq(LightSteps.tunnel_step(12, 25, 1), 1)
	assert_eq(LightSteps.tunnel_step(5, 25, 1), 2)
	assert_eq(LightSteps.tunnel_step(2, 25, 2), 3)
	assert_eq(LightSteps.tunnel_step(0, 25, 1), 0)


func after_each() -> void:
	MotionSetting.enabled = true
	MotionSetting.shake_enabled = true


func test_the_shake_toggle_removes_only_the_shakes() -> void:
	MotionSetting.enabled = true
	MotionSetting.shake_enabled = false
	assert_false(MotionSetting.shakes())
	MotionSetting.shake_enabled = true
	MotionSetting.enabled = false
	assert_false(MotionSetting.shakes())
	MotionSetting.enabled = true
	assert_true(MotionSetting.shakes())
