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
