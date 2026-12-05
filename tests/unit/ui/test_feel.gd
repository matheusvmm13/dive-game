extends GutTest

## S7-08: the light shafts, the screen fade and the bench cues follow the Settings toggles.

const SHAFTS := preload("res://src/ui/components/LightShafts.tscn")


func after_each() -> void:
	MotionSetting.enabled = true
	MotionSetting.shake_enabled = true


func test_light_shafts_fade_with_depth_and_vanish_in_the_last_third() -> void:
	var shafts: LightShafts = autofree(SHAFTS.instantiate())
	add_child(shafts)
	shafts.set_depth(0, 9)
	assert_true(shafts.visible)
	assert_eq(shafts.step, 1)
	var strong := shafts.shafts.texture
	shafts.set_depth(4, 9)
	assert_eq(shafts.step, 2)
	assert_ne(shafts.shafts.texture, strong, "the second third is fainter")
	shafts.set_depth(8, 9)
	assert_false(shafts.visible, "no shafts in the last third")


func test_light_shafts_stand_still_with_motion_off() -> void:
	MotionSetting.enabled = false
	var shafts: LightShafts = autofree(SHAFTS.instantiate())
	add_child(shafts)
	shafts.set_depth(0, 9)
	assert_eq(shafts.shafts.modulate.a, 1.0)
	assert_null(shafts._tween)
	MotionSetting.enabled = true
	shafts.set_depth(0, 9)
	assert_not_null(shafts._tween, "motion on breathes")


func test_light_shafts_keep_their_breath_between_refreshes() -> void:
	var shafts: LightShafts = autofree(SHAFTS.instantiate())
	add_child(shafts)
	shafts.set_depth(0, 9)
	var breath := shafts._tween
	assert_not_null(breath)
	shafts.set_depth(1, 9)
	assert_same(shafts._tween, breath, "a refresh on the same step does not restart the breath")


func test_the_motion_toggle_reaches_the_effects_that_are_already_on_screen() -> void:
	var title: TitleHero = autofree(preload("res://src/ui/components/TitleHero.tscn").instantiate())
	var shafts: LightShafts = autofree(SHAFTS.instantiate())
	var diver: CharacterView = title.get_node("Diver")
	add_child(title)
	add_child(shafts)
	shafts.set_depth(0, 9)
	await wait_process_frames(2)
	assert_true(title.stern_bubbles.emitting)
	assert_false(title.timer.is_stopped())
	assert_true(diver.body.is_playing())
	MotionSetting.enabled = false
	get_tree().call_group(&"motion_aware", &"apply_motion")
	assert_false(title.stern_bubbles.emitting)
	assert_true(title.timer.is_stopped())
	assert_null(title._bob)
	assert_false(diver.body.is_playing(), "the diver freezes")
	assert_null(shafts._tween)
	MotionSetting.enabled = true
	get_tree().call_group(&"motion_aware", &"apply_motion")
	assert_not_null(title._bob)
	assert_false(title.timer.is_stopped())
	assert_not_null(shafts._tween)


func test_a_second_screen_flash_is_not_cut_short_by_the_first() -> void:
	var shell: Node = autofree(preload("res://src/ui/screens/Shell.tscn").instantiate())
	add_child(shell)
	await wait_process_frames(2)
	shell._cue(&"archive_stamp")
	var first: Tween = shell._flash_tween
	shell._cue(&"quota_met_stamp")
	assert_false(first.is_valid(), "the first flash tween is replaced")
	await wait_seconds(0.15)
	assert_true(shell.get_node("Flash").visible, "the gold flash is still fading")
