extends SceneTree

## Balance sweep (GDD section 10.2, 10.3). The reference bot plays one stratum on many seeds
## with the stratum's real depth, dives and quota, from a fresh state, and the report says how
## often it wins. The gate (`gates.sh g2 M6`) parses the first line of the report:
##   stratum 1: depth 10, 3 dives, quota 27: win rate 92%, haul mean 31.3 p10 20 p50 32 p90 41, best first dive 19
## `haul` is the Archive Points banked when the stratum ends; `best first dive` is the richest
## first-dive haul (points carried to the submarine, before the bench), which REQ-RUN-010 keeps
## below the quota.
## Run: GODOT_MCP_RUNTIME=0 godot --headless -s scripts/balance_sweep.gd -- --seeds=300 --stratum=1
## Options: --belt-size=4 (the 4-slot experiment), --bot=careful|reckless, --profile=fresh|all,
## --quota=Q (try a quota other than the stratum file's), --out=<json file of the per-seed rows>.
## GODOT_MCP_RUNTIME=0 keeps the Godot MCP Toolkit runtime autoload off, so the run does not take a playtest port.

const MAX_STEPS := 3000
const BOT_CAREFUL := "careful"
const BOT_RECKLESS := "reckless"
const PROFILE_FRESH := "fresh"
const PROFILE_ALL := "all"


func _initialize() -> void:
	var seeds := int(_arg("--seeds", "300"))
	var stratum := int(_arg("--stratum", "1"))
	var options := {
		"belt_size": int(_arg("--belt-size", str(ConveyorState.BELT_SIZE))),
		"bot": _arg("--bot", BOT_CAREFUL),
		"profile": _arg("--profile", PROFILE_FRESH),
		"quota": int(_arg("--quota", "0")),
	}
	var rows := run(seeds, stratum, options)
	var out := _arg("--out", "")
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(rows))
	for line in report_lines(rows, stratum, options):
		print(line)
	ConveyorState.belt_size = ConveyorState.BELT_SIZE
	quit()


## `seeds` runs of one stratum (seeds 0 to seeds-1), one row each.
static func run(seeds: int, stratum: int, options: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	ConveyorState.belt_size = int(options.get("belt_size", ConveyorState.BELT_SIZE))
	for seed_value in seeds:
		rows.append(play(seed_value, stratum, options))
	ConveyorState.belt_size = ConveyorState.BELT_SIZE
	return rows


## One stratum on one seed. Returns the row `report_lines` reads.
static func play(seed_value: int, stratum: int, options: Dictionary) -> Dictionary:
	var session := GameSession.new(seed_value)
	session.start_stratum(seed_value, stratum)
	var state := session.run.state
	if str(options.get("profile", PROFILE_FRESH)) == PROFILE_FRESH:
		state.unlocked_tools = ToolUnlocks.fresh()
	if int(options.get("quota", 0)) > 0:
		state.level.quota = int(options.quota)
	var bot := DemoBot.new(session)
	if str(options.get("bot", BOT_CAREFUL)) == BOT_RECKLESS:
		bot.depth_cap_base = 5
		bot.depth_cap_step = 3
	var hauled: Array[int] = []
	var outcomes: Array[String] = []
	var last: RunSession.DiveSummary = null
	var stuck := false
	var steps := 0
	while session.screen != GameSession.SCREEN_RESULT and steps < MAX_STEPS:
		if bot.step() == DemoBot.STUCK:
			stuck = true
			break
		if session.last_dive != null and session.last_dive != last:
			last = session.last_dive
			hauled.append(last.points_hauled)
			outcomes.append(last.outcome)
		steps += 1
	return {
		"seed": seed_value,
		"won": session.screen == GameSession.SCREEN_RESULT and session.won(),
		"haul": state.archive_points,
		"quota": state.level.quota,
		"dives": state.level.dives,
		"depth": state.level.depth,
		"dives_used": outcomes.size(),
		"hauled": hauled,
		"outcomes": outcomes,
		"stuck": stuck,
	}


static func report_lines(rows: Array[Dictionary], stratum: int, options: Dictionary = {}) -> Array[String]:
	var lines: Array[String] = []
	if rows.is_empty():
		return lines
	var first: Dictionary = rows[0]
	var wins := 0
	var stuck := 0
	var best_first := 0
	var hauls: Array[int] = []
	for row in rows:
		if row.won:
			wins += 1
		if row.stuck:
			stuck += 1
		hauls.append(int(row.haul))
		if not row.hauled.is_empty():
			best_first = maxi(best_first, int(row.hauled[0]))
	hauls.sort()
	lines.append("stratum %d: depth %d, %d dives, quota %d: win rate %d%%, haul mean %.1f p10 %d p50 %d p90 %d, best first dive %d" % [
		stratum, first.depth, first.dives, first.quota, roundi(100.0 * wins / rows.size()),
		_mean(hauls), _pct(hauls, 0.1), _pct(hauls, 0.5), _pct(hauls, 0.9), best_first])
	lines.append("setup: %d seeds, bot %s, belt %d slots, profile %s, stuck %d" % [
		rows.size(), options.get("bot", BOT_CAREFUL), options.get("belt_size", ConveyorState.BELT_SIZE),
		options.get("profile", PROFILE_FRESH), stuck])
	for dive in range(1, int(first.dives) + 1):
		var gross: Array[int] = []
		var blackouts := 0
		var reached := 0
		for row in rows:
			if row.hauled.size() >= dive:
				reached += 1
				gross.append(int(row.hauled[dive - 1]))
				if row.outcomes[dive - 1] == TurnResolver.OUTCOME_BLACKOUT:
					blackouts += 1
		gross.sort()
		lines.append("dive %d: n=%d hauled mean=%.1f p10=%d p50=%d p90=%d max=%d blackouts=%d" % [
			dive, reached, _mean(gross), _pct(gross, 0.1), _pct(gross, 0.5), _pct(gross, 0.9),
			gross[-1] if not gross.is_empty() else 0, blackouts])
	return lines


## The win rate of a report line as a whole percent, or -1 when the line does not parse.
static func win_rate_of(line: String) -> int:
	var found := RegEx.create_from_string("win rate (\\d+)%").search(line)
	return int(found.get_string(1)) if found != null else -1


static func _mean(values: Array[int]) -> float:
	var total := 0
	for v in values:
		total += v
	return float(total) / maxi(values.size(), 1)


static func _pct(sorted_values: Array[int], share: float) -> int:
	if sorted_values.is_empty():
		return 0
	return sorted_values[clampi(int(share * sorted_values.size()), 0, sorted_values.size() - 1)]


static func _arg(name: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name + "="):
			return arg.get_slice("=", 1)
	return fallback
