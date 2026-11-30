class_name RebreatherCard
extends RefCounted

## Rebreather play: restore O2 equal to strength. Oxygen that would overflow
## the tank overcharges into batteries. Level II also arms the Scrubber for this
## turn's drain and purges vent TempWeight.


static func play(dive: TurnResolver, slot_index: int, batteries_spent: int) -> bool:
	var strength := dive.card_strength(ConveyorState.ID_REBREATHER, slot_index, batteries_spent)
	if strength < 0:
		return false
	var level := dive.run.level_of(ConveyorState.ID_REBREATHER)
	dive.commit_card(slot_index, batteries_spent)
	var restored := dive.o2 + ActionCards.rebreather_o2_gain(strength)
	var overflow := maxi(0, restored - dive.max_o2())
	dive.o2 = mini(restored, dive.max_o2())
	for _i in ActionCards.rebreather_overcharge_batteries(overflow, level):
		dive.conveyor.gain_battery()
	if level >= RunState.LEVEL_II:
		dive.scrubber_reduction = ActionCards.rebreather_drain_reduction(strength, level)
		dive.temp_weight = 0
	return true
