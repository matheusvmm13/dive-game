extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func test_quota_tier_boundaries():
	var cases := {
		0: Quota.DEFEAT, 44: Quota.DEFEAT,
		45: Quota.BRONZE, 64: Quota.BRONZE,
		65: Quota.SILVER, 84: Quota.SILVER,
		85: Quota.GOLD, 140: Quota.GOLD,
	}
	for points in cases:
		assert_eq(Quota.tier_for(points), cases[points], "%d pts" % points)


func _finished_run(points: int) -> RunLoop:
	var run := RunLoop.new(Factory.straight(4))
	run.state.banked_points = points
	for _i in 3:
		run.begin_dive()
		run.resolver.resolve_arrival_at_sub()
		run.end_dive()
	return run


func test_final_tier_is_unavailable_until_the_third_dive_ends():
	var run := RunLoop.new(Factory.straight(4))
	run.state.banked_points = 100
	assert_eq(run.final_tier(), Quota.NONE)
	run.begin_dive()
	run.resolver.resolve_arrival_at_sub()
	run.end_dive()
	assert_eq(run.final_tier(), Quota.NONE, "only one dive done")


func test_final_tier_uses_the_points_left_after_the_run():
	assert_eq(_finished_run(44).final_tier(), Quota.DEFEAT)
	assert_eq(_finished_run(45).final_tier(), Quota.BRONZE)
	assert_eq(_finished_run(70).final_tier(), Quota.SILVER)
	assert_eq(_finished_run(90).final_tier(), Quota.GOLD)
