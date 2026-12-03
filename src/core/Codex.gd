class_name Codex
extends RefCounted

## Lore only: 15 relic entries and 5 stratum entries. No rule effect.
## "Found" for a relic means it reached the Sorting Bench. A stratum entry
## unlocks when the first dive of that stratum starts. NEW stays set until
## a later screen clears it.

var found_relics: Dictionary = {}
var new_relics: Dictionary = {}
var found_strata: Dictionary = {}
var new_strata: Dictionary = {}


func _init() -> void:
	for relic in RelicSource.all_relics():
		found_relics[relic.id] = false
		new_relics[relic.id] = false
	for row in StratumTable.all():
		var id := stratum_id(row.index)
		found_strata[id] = false
		new_strata[id] = false


static func stratum_id(stratum_number: int) -> String:
	return StratumTable.at(stratum_number).stratum_name.to_lower()


func entry_count() -> int:
	return found_relics.size() + found_strata.size()


func note_bench(relic_id: String) -> void:
	if not found_relics.has(relic_id) or found_relics[relic_id]:
		return
	found_relics[relic_id] = true
	new_relics[relic_id] = true


func note_stratum_start(stratum_number: int) -> void:
	var id := stratum_id(stratum_number)
	if not found_strata.has(id) or found_strata[id]:
		return
	found_strata[id] = true
	new_strata[id] = true


func duplicate_state() -> Codex:
	var copy := Codex.new()
	copy.found_relics = found_relics.duplicate()
	copy.new_relics = new_relics.duplicate()
	copy.found_strata = found_strata.duplicate()
	copy.new_strata = new_strata.duplicate()
	return copy
