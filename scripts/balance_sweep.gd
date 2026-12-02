extends SceneTree

## Balance sweep: the demo bot plays whole levels with an unreachable quota and four
## dives, recording what it banks (and how each dive ends). The cumulative haul after
## dive k is what a k-dive level asks for, so the win rate of any quota follows from it.
## `--level=N` plays free level N (its real trench depth, so the ramp is included); the
## report ends with the win rate at that level's real dive count and quota.
## Run: GODOT_MCP_RUNTIME=0 godot --headless -s scripts/balance_sweep.gd -- --seeds=300 [--level=0] [--out=/tmp/sweep.json]
## GODOT_MCP_RUNTIME=0 keeps the Godot MCP Toolkit runtime autoload off, so the run does not take a playtest port.

const MAX_STEPS := 3000


func _initialize() -> void:
	var seeds := int(_arg("--seeds", "200"))
	var rows: Array[Dictionary] = []
	for seed_value in seeds:
		rows.append(_play(seed_value))
	var out := str(_arg("--out", ""))
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(rows))
	_report(rows)
	quit()


func _play(seed_value: int) -> Dictionary:
	var session := GameSession.new(seed_value)
	session.start_free_level(seed_value, int(_arg("--level", "0")))
	session.run.state.level = LevelConfig.new(4, 999999, session.run.trench.length())
	var bot := DemoBot.new(session)
	bot.depth_cap_base = int(_arg("--cap-base", str(bot.depth_cap_base)))
	bot.depth_cap_step = int(_arg("--cap-step", str(bot.depth_cap_step)))
	bot.return_margin = int(_arg("--margin", str(bot.return_margin)))
	bot.rows_per_turn_home = float(_arg("--rows", str(bot.rows_per_turn_home)))
	var cumulative: Array[int] = []
	var outcomes: Array[String] = []
	var last: GameSession.DiveSummary = null
	var steps := 0
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		if bot.step() == DemoBot.STUCK:
			break
		if session.last_dive != null and session.last_dive != last and not session.has_workbench():
			last = session.last_dive
			outcomes.append(last.outcome)
			cumulative.append(session.run.state.research_points)
		steps += 1
	return {"seed": seed_value, "cumulative": cumulative, "outcomes": outcomes, "steps": steps}


func _report(rows: Array[Dictionary]) -> void:
	print("seeds: ", rows.size())
	var level := LevelConfig.for_level(int(_arg("--level", "0")))
	var level_wins := 0
	var best_first := 0
	var hauls: Array[int] = []
	for row in rows:
		if row.cumulative.size() >= level.dives:
			hauls.append(row.cumulative[level.dives - 1])
			if row.cumulative[level.dives - 1] >= level.quota:
				level_wins += 1
		if not row.cumulative.is_empty():
			best_first = maxi(best_first, row.cumulative[0])
	hauls.sort()
	print("level %s: depth %d, %d dives, quota %d: win rate %d%%, haul mean %.1f p10 %d p50 %d p90 %d, best first dive %d" % [_arg("--level", "0"), level.depth, level.dives, level.quota, roundi(100.0 * level_wins / rows.size()), _mean(hauls), _pct(hauls, 0.1), _pct(hauls, 0.5), _pct(hauls, 0.9), best_first])
	for dive in range(1, 5):
		var haul: Array[int] = []
		var blackouts := 0
		for row in rows:
			if row.cumulative.size() >= dive:
				var before: int = row.cumulative[dive - 2] if dive > 1 else 0
				haul.append(row.cumulative[dive - 1] - before)
				if row.outcomes[dive - 1] == TurnResolver.OUTCOME_BLACKOUT:
					blackouts += 1
		haul.sort()
		print("dive %d: n=%d mean=%.1f p10=%d p50=%d p90=%d max=%d blackouts=%d" % [dive, haul.size(), _mean(haul), _pct(haul, 0.1), _pct(haul, 0.5), _pct(haul, 0.9), haul[-1] if not haul.is_empty() else 0, blackouts])
	for dive in range(2, 5):
		var totals: Array[int] = []
		for row in rows:
			if row.cumulative.size() >= dive:
				totals.append(row.cumulative[dive - 1])
		totals.sort()
		print("cumulative %d dives: mean=%.1f p10=%d p50=%d p90=%d max=%d" % [dive, _mean(totals), _pct(totals, 0.1), _pct(totals, 0.5), _pct(totals, 0.9), totals[-1] if not totals.is_empty() else 0])
	for dive in range(2, 5):
		var line := "win rate %d dives:" % dive
		for quota in range(10, 70, 2):
			var wins := 0
			for row in rows:
				if row.cumulative.size() >= dive and row.cumulative[dive - 1] >= quota:
					wins += 1
			line += " %d:%d%%" % [quota, roundi(100.0 * wins / rows.size())]
		print(line)


func _mean(values: Array[int]) -> float:
	var total := 0
	for v in values:
		total += v
	return float(total) / maxi(values.size(), 1)


func _pct(sorted_values: Array[int], share: float) -> int:
	if sorted_values.is_empty():
		return 0
	return sorted_values[clampi(int(share * sorted_values.size()), 0, sorted_values.size() - 1)]


func _arg(name: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name + "="):
			return arg.get_slice("=", 1)
	return fallback
