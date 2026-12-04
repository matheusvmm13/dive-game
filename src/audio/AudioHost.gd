extends Node

## Autoload Audio. Thin host around AudioDirector. No signals.
## This script has no class_name: the autoload name is the global name.

var _director := AudioDirector.new()


func play_sfx(event: StringName) -> void:
	_director.play_sfx(event)


func play_ambient(stratum_id: StringName) -> void:
	_director.play_ambient(stratum_id)


func play_music(track: StringName) -> void:
	_director.play_music(track)


func set_bus_volume(bus: StringName, db: float) -> void:
	_director.set_bus_volume(bus, db)
