extends Node

## Autoload Profile. Owns one ProfileData. Signals carry strings, never the profile.
## This script has no class_name. Disk loads when a caller asks, not from _ready,
## so the test suite does not write user://.

signal changed
signal load_failed(message: String)

var _profile: ProfileData
var _store: SaveStore


func view_models() -> ProfileViews:
	_ensure()
	var views := ProfileViews.new()
	views.codex = CodexModel.new()
	views.codex.entries = _profile.codex_relics.duplicate(true)
	views.settings = SettingsModel.new()
	views.settings.master = float(_profile.settings.get("master", 1.0))
	views.settings.music = float(_profile.settings.get("music", 1.0))
	views.settings.sfx = float(_profile.settings.get("sfx", 1.0))
	views.settings.screen_shake = bool(_profile.settings.get("screen_shake", true))
	views.settings.motion = bool(_profile.settings.get("motion", true))
	return views


## Shell calls this once at boot. Tests pass their own SaveStore and never use the autoload.
func load_from(store: SaveStore) -> void:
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


func _ensure() -> void:
	if _profile == null:
		_profile = ProfileData.fresh()
