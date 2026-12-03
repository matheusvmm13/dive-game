class_name AudioDirector
extends RefCounted

## Player pool, buses and the ambient crossfade. Tests use this object.
## The host only forwards the four calls. It does not read the run.


func play_sfx(_event: StringName) -> void:
	pass


func play_ambient(_stratum_id: StringName) -> void:
	pass


func play_music(_track: StringName) -> void:
	pass


func set_bus_volume(_bus: StringName, _db: float) -> void:
	pass
