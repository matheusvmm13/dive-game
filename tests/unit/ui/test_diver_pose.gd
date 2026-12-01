extends GutTest


func test_a_resting_diver_swims_in_place():
	assert_eq(DiverPose.pick(3.0, 0.0), "swim")
	assert_eq(DiverPose.pick(0.0, 0.0), "swim")


func test_a_diver_between_rows_kicks_hard():
	assert_eq(DiverPose.pick(3.4, 0.0), "fast")
	assert_eq(DiverPose.pick(2.97, 0.0), "fast")


func test_a_tiny_rounding_error_is_not_movement():
	assert_eq(DiverPose.pick(3.004, 0.0), "swim")


func test_a_hurt_timer_wins_over_everything():
	assert_eq(DiverPose.pick(3.4, 0.2), "hurt")
	assert_eq(DiverPose.pick(3.0, 0.01), "hurt")


func test_every_pose_has_frames_in_the_pack():
	for pose in [DiverPose.SWIM, DiverPose.FAST, DiverPose.HURT]:
		assert_gt(PackArt.frame_count("player_" + pose), 0, pose)


func test_the_hurt_flash_lasts_a_fraction_of_a_second():
	assert_between(DiverPose.HURT_TIME, 0.2, 0.8)
