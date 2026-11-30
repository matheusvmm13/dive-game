extends SceneTree

## Dev tool: plays the DemoBot over a range of seeds and prints how each run went.
## godot --headless -s scripts/bot_stats.gd

func _init() -> void:
	for seed_value in range(1, 13):
		var session := GameSession.new(seed_value)
		var bot := DemoBot.new(session)
		var steps := 0
		var dives := []
		while session.screen != GameSession.SCREEN_RESULT and steps < 600:
			var before_dive := session.run.state.dive_number
			var label := bot.step()
			if label == DemoBot.STUCK:
				break
			steps += 1
			if session.last_dive != null and session.screen != GameSession.SCREEN_DIVING and (dives.size() < session.run.state.dive_number):
				dives.append("%s%+d/%d" % [session.last_dive.outcome.substr(0, 3), session.last_dive.points_banked, session.last_dive.points_lost])
		print("seed %2d: %3d steps, %s, banked %d, tier %s, upgrades %d gear %d" % [seed_value, steps, dives, session.run.state.banked_points, session.final_tier(), session.run.state.upgraded_card_count(), session.run.state.gear.size()])
	quit()
