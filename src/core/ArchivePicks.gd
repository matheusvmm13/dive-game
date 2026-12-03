class_name ArchivePicks
extends RefCounted

## Picks come from the profile, not from Archive Points. Two new relic types
## make one pick (the odd type waits in relic_types_carry). The first clear of
## stratum 3 and of stratum 5 each make one more. 15 types and both clears
## make 9. Spending a pick unlocks one tool for the next run.


static func note_types(profile: ProfileData, relic_ids: Array) -> int:
	var fresh_count := 0
	for id in relic_ids:
		var key := String(id)
		if not profile.codex_relics.has(key):
			continue
		var row: Dictionary = profile.codex_relics[key]
		if row.get("found", false):
			continue
		row["found"] = true
		row["new"] = true
		profile.codex_relics[key] = row
		fresh_count += 1
	var pool: int = profile.relic_types_carry + fresh_count
	var earned := int(pool / 2)
	profile.relic_types_carry = pool - earned * 2
	profile.archive_picks_unspent += earned
	return earned


## Copies this run's Codex finds into the profile. A Training run copies nothing.
static func bank_discoveries(profile: ProfileData, state: RunState) -> int:
	if state.training:
		return 0
	var ids: Array = []
	for key in state.codex.found_relics.keys():
		if state.codex.found_relics[key]:
			ids.append(String(key))
	return note_types(profile, ids)


static func note_clear(profile: ProfileData, stratum_number: int) -> int:
	var key := ""
	if stratum_number == 3:
		key = "stratum_3"
	elif stratum_number == 5:
		key = "stratum_5"
	else:
		return 0
	if profile.first_clear.get(key, false):
		return 0
	profile.first_clear[key] = true
	profile.archive_picks_unspent += 1
	return 1


## False when there is no unspent pick, or the tool is unknown or already unlocked.
## Archive Points on a run are not touched.
static func spend(profile: ProfileData, tool_id: String) -> bool:
	if profile.archive_picks_unspent < 1:
		return false
	var granted := ToolUnlocks.grant(profile.unlocked_tools, tool_id)
	if granted.size() == profile.unlocked_tools.size():
		return false
	profile.unlocked_tools = granted
	profile.archive_picks_unspent -= 1
	return true


static func climate_ready(profile: ProfileData) -> bool:
	var saw_five := false
	for relic in RelicSource.all_relics():
		if relic.tier != 5:
			continue
		saw_five = true
		var row: Dictionary = profile.codex_relics.get(relic.id, {})
		if not row.get("found", false):
			return false
	return saw_five
