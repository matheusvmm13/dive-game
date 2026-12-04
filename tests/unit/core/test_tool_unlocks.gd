extends GutTest


func test_req_codex_008_fresh_profile_unlocks_three_starter_tools():
	var unlocked := ToolUnlocks.fresh()
	assert_eq(unlocked.size(), 3)
	assert_true(unlocked.has(Tools.SPARE_TANK))
	assert_true(unlocked.has(Tools.REVERSE_GEAR))
	assert_true(unlocked.has(Tools.EMERGENCY_OVERCLOCK))
	var locked := ToolUnlocks.locked(unlocked)
	assert_eq(locked.size(), 9)
	for id in locked:
		assert_false(unlocked.has(id))
	assert_eq(unlocked.size() + locked.size(), Tools.ALL.size())
