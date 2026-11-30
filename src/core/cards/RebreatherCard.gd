class_name RebreatherCard
extends RefCounted

## Rebreather. +X oxygen up to the maximum; L2 also waives treasure drain next turn.


static func play(dive: TurnResolver, strength: int) -> void:
	dive.o2 = mini(dive.o2 + strength, dive.max_o2())
	if dive.run.level_of(ConveyorState.ID_REBREATHER) >= RunState.LEVEL_II:
		dive.ignore_drain_next = true
