class_name ProfileSave
extends RefCounted

## profile.json. A missing file is created once, and that is the only moment the
## old tutorial.cfg Training flag is read. A corrupt file stays quarantined until
## New Run writes a fresh profile. A newer version is left untouched.


const CORRUPT_MESSAGE := "Save could not be read."
const NEWER_MESSAGE := "Save is from a newer version"


static func load(store: SaveStore, tutorial: TutorialProgress = null) -> Dictionary:
	if not store.exists("profile"):
		if store.quarantined("profile"):
			return _error("corrupt", CORRUPT_MESSAGE)
		var created := ProfileData.fresh()
		_import_tutorial(created, tutorial)
		store.write_document("profile", created.to_dict())
		return _ok(created)
	var loaded := store.read_document("profile")
	if loaded["error"] == "newer":
		return _error("newer", NEWER_MESSAGE)
	if not loaded["ok"]:
		return _error(String(loaded["error"]), CORRUPT_MESSAGE)
	var profile := ProfileData.from_dict(loaded["data"])
	if profile == null:
		store.quarantine("profile")
		return _error("corrupt", CORRUPT_MESSAGE)
	return _ok(profile)


static func save(store: SaveStore, profile: ProfileData) -> bool:
	return store.write_document("profile", profile.to_dict())


## New Run: a fresh profile on disk. The `.corrupt` copy is left for a bug report.
static func start_new(store: SaveStore) -> ProfileData:
	var created := ProfileData.fresh()
	store.write_document("profile", created.to_dict())
	return created


static func _import_tutorial(profile: ProfileData, tutorial: TutorialProgress) -> void:
	if tutorial == null:
		return
	profile.training_done = tutorial.is_completed()
	profile.lessons_done = tutorial.levels_done()


static func _ok(profile: ProfileData) -> Dictionary:
	return {
		"ok": true,
		"profile": profile,
		"error": "",
		"message": "",
		"continue_enabled": true,
		"new_run_enabled": true,
	}


## Dive keys share one context. Archive All is the bench context.
const DIVE_ACTIONS: Array[StringName] = [
	&"slot_1", &"slot_2", &"slot_3", &"slot_4", &"slot_5",
	&"preview_up", &"preview_down", &"confirm", &"cancel",
	&"flush", &"add_power_cell", &"tools", &"cycle_backpack", &"pause", &"legend",
]
const BENCH_ACTIONS: Array[StringName] = [&"archive_all"]


## Empty string when the key is stored. A clash returns "Key already used by <action>".
static func remap(profile: ProfileData, action: StringName, event: InputEventKey) -> String:
	var used := _clash(profile, action, event)
	if used != &"":
		return "Key already used by %s" % String(used)
	if profile.input_map == null:
		profile.input_map = {}
	profile.input_map[String(action)] = [_event_dict(event)]
	apply_input(profile)
	return ""


## Replace each stored action's events. Actions missing from the profile keep the project default.
static func apply_input(profile: ProfileData) -> void:
	if profile == null:
		return
	for action in profile.input_map:
		if not InputMap.has_action(String(action)):
			continue
		InputMap.action_erase_events(String(action))
		for data in profile.input_map[action]:
			if typeof(data) != TYPE_DICTIONARY or String(data.get("type", "")) != "key":
				continue
			InputMap.action_add_event(String(action), _event_from(data))


static func _clash(profile: ProfileData, action: StringName, event: InputEventKey) -> StringName:
	var code := _code_of(event)
	if code == 0:
		return &""
	for other in _context(action):
		if other == action:
			continue
		for existing in _events_of(profile, other):
			if _code_of(existing) == code:
				return other
	return &""


static func _context(action: StringName) -> Array[StringName]:
	if BENCH_ACTIONS.has(action):
		return BENCH_ACTIONS
	return DIVE_ACTIONS


static func _events_of(profile: ProfileData, action: StringName) -> Array[InputEventKey]:
	var found: Array[InputEventKey] = []
	if profile.input_map.has(String(action)):
		for data in profile.input_map[String(action)]:
			if typeof(data) == TYPE_DICTIONARY:
				found.append(_event_from(data))
		return found
	for event in InputMap.action_get_events(String(action)):
		if event is InputEventKey:
			found.append(event)
	return found


static func _event_dict(event: InputEventKey) -> Dictionary:
	return {
		"type": "key",
		"keycode": int(event.keycode),
		"physical_keycode": int(event.physical_keycode),
	}


static func _event_from(data: Dictionary) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = int(data.get("keycode", 0))
	event.physical_keycode = int(data.get("physical_keycode", 0))
	return event


static func _code_of(event: InputEventKey) -> int:
	if event.physical_keycode != 0:
		return int(event.physical_keycode)
	return int(event.keycode)


static func _error(code: String, message: String) -> Dictionary:
	return {
		"ok": false,
		"profile": null,
		"error": code,
		"message": message,
		"continue_enabled": false,
		"new_run_enabled": true,
	}
