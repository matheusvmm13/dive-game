class_name FlushLabels
extends RefCounted

## The soft-cycle flush as the player reads it: slots 3-5 each get a tab over their
## card; the Slot 5 tab earns a battery (`+1 BAT`), the Slot 3 and 4 tabs only
## cycle the belt (`CYCLE`).


static func for_slot(slot_index: int) -> String:
	if ConveyorState.earns_battery(slot_index):
		return "+1 BAT"
	if slot_index >= ConveyorState.FIRST_FLUSH_SLOT and slot_index < ConveyorState.BATTERY_FLUSH_SLOT:
		return "CYCLE"
	return ""


## The slots that get a tab: 3 to 5, but only those the belt has.
static func tab_slots(conveyor: ConveyorState) -> Array[int]:
	var slots: Array[int] = []
	for slot in range(ConveyorState.FIRST_FLUSH_SLOT, ConveyorState.BATTERY_FLUSH_SLOT + 1):
		if conveyor.can_flush(slot):
			slots.append(slot)
	return slots


## A battery flush with the wallet already full still cycles, but earns nothing.
static func battery_wasted(slot_index: int, conveyor: ConveyorState) -> bool:
	return ConveyorState.earns_battery(slot_index) and conveyor.batteries >= conveyor.max_batteries


static func hint(slot_index: int) -> String:
	if ConveyorState.earns_battery(slot_index):
		return "FLUSH SLOT %d: +1 BATTERY" % slot_index
	return "FLUSH SLOT %d: CYCLE, NO BATTERY" % slot_index
