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


static func _error(code: String, message: String) -> Dictionary:
	return {
		"ok": false,
		"profile": null,
		"error": code,
		"message": message,
		"continue_enabled": false,
		"new_run_enabled": true,
	}
