class_name ProfileData
extends RefCounted

## The profile schema (ARCHITECTURE 3h). JSON numbers come back as float;
## `from_dict` casts every numeric field. A missing top-level field or a wrong
## type is rejected so the caller can quarantine the file.

var codex_relics: Dictionary = {}
var codex_strata: Dictionary = {}
var unlocked_tools: Array[String] = []
var archive_picks_unspent: int = 0
var relic_types_carry: int = 0
var first_clear: Dictionary = {"stratum_3": false, "stratum_5": false}
var training_done: bool = false
var lessons_done: int = 0
var settings: Dictionary = {}
var input_map: Dictionary = {}


static func fresh() -> ProfileData:
	var profile := ProfileData.new()
	profile.unlocked_tools = ToolUnlocks.fresh()
	profile.settings = _default_settings()
	for relic in RelicSource.all_relics():
		profile.codex_relics[relic.id] = {"found": false, "new": false}
	for row in Strata.all():
		profile.codex_strata[Codex.stratum_id(row.index)] = {"found": false, "new": false}
	return profile


func to_dict() -> Dictionary:
	return {
		"version": SaveStore.VERSION,
		"codex_relics": _copy_entries(codex_relics),
		"codex_strata": _copy_entries(codex_strata),
		"unlocked_tools": _tool_list(),
		"archive_picks_unspent": archive_picks_unspent,
		"relic_types_carry": relic_types_carry,
		"first_clear": {
			"stratum_3": bool(first_clear.get("stratum_3", false)),
			"stratum_5": bool(first_clear.get("stratum_5", false)),
		},
		"training_done": training_done,
		"lessons_done": lessons_done,
		"settings": {
			"master": float(settings.get("master", 1.0)),
			"music": float(settings.get("music", 1.0)),
			"sfx": float(settings.get("sfx", 1.0)),
			"screen_shake": bool(settings.get("screen_shake", true)),
			"motion": bool(settings.get("motion", true)),
		},
		"input_map": input_map.duplicate(true),
	}


## Null when a required field is missing or has the wrong type.
static func from_dict(data: Dictionary) -> ProfileData:
	if not _shape_ok(data):
		return null
	var profile := fresh()
	profile.archive_picks_unspent = int(data["archive_picks_unspent"])
	profile.relic_types_carry = int(data["relic_types_carry"])
	profile.training_done = data["training_done"]
	profile.lessons_done = int(data["lessons_done"])
	profile.first_clear = {
		"stratum_3": data["first_clear"]["stratum_3"],
		"stratum_5": data["first_clear"]["stratum_5"],
	}
	profile.settings = {
		"master": float(data["settings"]["master"]),
		"music": float(data["settings"]["music"]),
		"sfx": float(data["settings"]["sfx"]),
		"screen_shake": data["settings"]["screen_shake"],
		"motion": data["settings"]["motion"],
	}
	profile.unlocked_tools = _tools_from(data["unlocked_tools"])
	profile.codex_relics = _entries_from(data["codex_relics"], profile.codex_relics)
	profile.codex_strata = _entries_from(data["codex_strata"], profile.codex_strata)
	profile.input_map = _input_from(data["input_map"])
	return profile


func apply_to_codex(codex: Codex) -> void:
	_apply_entries(codex.found_relics, codex.new_relics, codex_relics)
	_apply_entries(codex.found_strata, codex.new_strata, codex_strata)


## Copies a finished run's finds into this profile. Training copies nothing.
func absorb_run(state: RunState, cleared: bool) -> void:
	if state == null or state.training:
		return
	ArchivePicks.bank_discoveries(self, state)
	if cleared:
		ArchivePicks.note_clear(self, state.stratum_index)
	for key in state.codex.found_strata.keys():
		if not state.codex.found_strata[key]:
			continue
		var row: Dictionary = codex_strata.get(key, {"found": false, "new": false})
		row["found"] = true
		if bool(state.codex.new_strata.get(key, false)):
			row["new"] = true
		codex_strata[key] = row


func _apply_entries(found: Dictionary, fresh_flags: Dictionary, saved: Dictionary) -> void:
	for key in found.keys():
		var row: Dictionary = saved.get(key, {"found": false, "new": false})
		found[key] = bool(row.get("found", false))
		fresh_flags[key] = bool(row.get("new", false))


func _tool_list() -> Array:
	var out: Array = []
	for id in unlocked_tools:
		out.append(String(id))
	return out


static func _default_settings() -> Dictionary:
	return {
		"master": 1.0,
		"music": 1.0,
		"sfx": 1.0,
		"screen_shake": true,
		"motion": true,
	}


static func _copy_entries(entries: Dictionary) -> Dictionary:
	var copy := {}
	for key in entries.keys():
		var row: Dictionary = entries[key]
		copy[String(key)] = {"found": bool(row.get("found", false)), "new": bool(row.get("new", false))}
	return copy


static func _shape_ok(data: Dictionary) -> bool:
	for key in ["codex_relics", "codex_strata", "first_clear", "settings", "input_map"]:
		if typeof(data.get(key)) != TYPE_DICTIONARY:
			return false
	if typeof(data.get("unlocked_tools")) != TYPE_ARRAY:
		return false
	if not _number(data.get("archive_picks_unspent")) or not _number(data.get("relic_types_carry")):
		return false
	if not _number(data.get("lessons_done")) or typeof(data.get("training_done")) != TYPE_BOOL:
		return false
	var clears: Dictionary = data["first_clear"]
	if typeof(clears.get("stratum_3")) != TYPE_BOOL or typeof(clears.get("stratum_5")) != TYPE_BOOL:
		return false
	var settings: Dictionary = data["settings"]
	for key in ["master", "music", "sfx"]:
		if not _number(settings.get(key)):
			return false
	if typeof(settings.get("screen_shake")) != TYPE_BOOL or typeof(settings.get("motion")) != TYPE_BOOL:
		return false
	for id in data["unlocked_tools"]:
		if typeof(id) != TYPE_STRING:
			return false
	if not _entries_ok(data["codex_relics"]) or not _entries_ok(data["codex_strata"]):
		return false
	return _input_ok(data["input_map"])


static func _entries_ok(entries: Dictionary) -> bool:
	for key in entries.keys():
		if typeof(entries[key]) != TYPE_DICTIONARY:
			return false
		var row: Dictionary = entries[key]
		if typeof(row.get("found")) != TYPE_BOOL or typeof(row.get("new")) != TYPE_BOOL:
			return false
	return true


static func _entries_from(saved: Dictionary, defaults: Dictionary) -> Dictionary:
	var merged := {}
	for key in defaults.keys():
		merged[key] = {"found": false, "new": false}
	for key in saved.keys():
		var row: Dictionary = saved[key]
		merged[String(key)] = {"found": row["found"], "new": row["new"]}
	return merged


static func _tools_from(raw: Array) -> Array[String]:
	var out: Array[String] = []
	for id in raw:
		out.append(String(id))
	return out


static func _input_ok(raw: Dictionary) -> bool:
	for action in raw.keys():
		if typeof(raw[action]) != TYPE_ARRAY:
			return false
		for event in raw[action]:
			if typeof(event) != TYPE_DICTIONARY:
				return false
			if typeof(event.get("type", "")) != TYPE_STRING:
				return false
	return true


static func _input_from(raw: Dictionary) -> Dictionary:
	var out := {}
	for action in raw.keys():
		var events: Array = []
		for event in raw[action]:
			var copy: Dictionary = event.duplicate()
			if copy.has("keycode"):
				copy["keycode"] = int(copy["keycode"])
			if copy.has("physical_keycode"):
				copy["physical_keycode"] = int(copy["physical_keycode"])
			events.append(copy)
		out[String(action)] = events
	return out


static func _number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT
