extends Node

## Autoload Profile. Owns one ProfileData. Signals carry strings, never the profile.
## This script has no class_name. Disk loads when a caller asks, not from _ready,
## so the test suite does not write user://.

signal changed
signal load_failed(message: String)

var _profile: ProfileData
var _store: SaveStore
var _defaults: Dictionary = {}


func view_models() -> ProfileViews:
	_ensure()
	var views := ProfileViews.new()
	views.codex = _codex_model()
	views.settings = _settings_model()
	return views


## Shell calls this once at boot. Tests pass their own SaveStore and never use the autoload.
func load_from(store: SaveStore) -> void:
	ContentLoader.ensure()
	_capture_defaults()
	_store = store
	var loaded := ProfileSave.load(store)
	if not loaded["ok"]:
		load_failed.emit(String(loaded["message"]))
		_profile = ProfileData.fresh()
		return
	_profile = loaded["profile"]
	ProfileSave.apply_input(_profile)
	changed.emit()


func save() -> bool:
	if _store == null or _profile == null:
		return false
	return ProfileSave.save(_store, _profile)


## Empty string when the key is stored. A clash returns the profile message.
func remap_action(action: StringName, event: InputEvent) -> String:
	if not (event is InputEventKey):
		return ""
	_ensure()
	_capture_defaults()
	var message := ProfileSave.remap(_profile, action, event as InputEventKey)
	if message == "":
		save()
	return message


func reset_keys() -> void:
	_ensure()
	_capture_defaults()
	_profile.input_map = {}
	for action in _defaults:
		if not InputMap.has_action(String(action)):
			continue
		InputMap.action_erase_events(String(action))
		for event in _defaults[action]:
			InputMap.action_add_event(String(action), (event as InputEventKey).duplicate())
	save()
	changed.emit()


func set_bus(bus: StringName, linear: float) -> void:
	_ensure()
	_profile.settings[String(bus)] = linear
	save()


func set_toggle(toggle_name: StringName, on: bool) -> void:
	_ensure()
	_profile.settings[String(toggle_name)] = on
	save()


func _ensure() -> void:
	ContentLoader.ensure()
	if _profile == null:
		_profile = ProfileData.fresh()


func _settings_model() -> SettingsModel:
	var model := SettingsModel.new()
	model.master = float(_profile.settings.get("master", 1.0))
	model.music = float(_profile.settings.get("music", 1.0))
	model.sfx = float(_profile.settings.get("sfx", 1.0))
	model.screen_shake = bool(_profile.settings.get("screen_shake", true))
	model.motion = bool(_profile.settings.get("motion", true))
	return model


func _codex_model() -> CodexModel:
	var model := CodexModel.new()
	var found_count := 0
	for relic in RelicSource.all_relics():
		var row: Dictionary = _profile.codex_relics.get(relic.id, {"found": false, "new": false})
		var found := bool(row.get("found", false))
		if found:
			found_count += 1
		model.entries[String(relic.id)] = {
			"name": relic.display_name,
			"found": found,
			"new": bool(row.get("new", false)),
			"flavor": relic.flavor_line,
		}
	for stratum in Strata.all():
		var id := Codex.stratum_id(stratum.index)
		var row: Dictionary = _profile.codex_strata.get(id, {"found": false, "new": false})
		var found := bool(row.get("found", false))
		if found:
			found_count += 1
		model.entries[id] = {
			"name": stratum.stratum_name,
			"found": found,
			"new": bool(row.get("new", false)),
			"flavor": "",
		}
	var total := model.entries.size()
	if found_count == 0:
		model.progress_line = "0%  Dive to find relics"
	elif total == 0:
		model.progress_line = "0%"
	else:
		model.progress_line = "%d%%" % int(found_count * 100 / total)
	if int(_profile.relic_types_carry) % 2 == 1:
		model.next_pick_line = "Next Archive Pick: 1 more new relic type"
	else:
		model.next_pick_line = "Archive Picks: %d" % _profile.archive_picks_unspent
	return model


func _capture_defaults() -> void:
	if not _defaults.is_empty():
		return
	for action in ProfileSave.DIVE_ACTIONS:
		_defaults[String(action)] = _copy_events(action)
	for action in ProfileSave.BENCH_ACTIONS:
		_defaults[String(action)] = _copy_events(action)


func _copy_events(action: StringName) -> Array:
	var copied: Array = []
	for event in InputMap.action_get_events(String(action)):
		if event is InputEventKey:
			copied.append((event as InputEventKey).duplicate())
	return copied
