class_name CodexModel
extends RefCounted

## Codex grid state. Keys are relic ids. The screen does not read ProfileData.

var entries: Dictionary = {}
var progress_line: String = ""
var next_pick_line: String = ""


## The tier (1-5) of a relic entry, or 0 for a stratum entry.
static func tier_of(id: String) -> int:
	if RelicSource.content == null or not RelicSource.content.relics.has(id):
		return 0
	return RelicSource.content.relic(id).tier
