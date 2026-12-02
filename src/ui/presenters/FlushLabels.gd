class_name FlushLabels
extends RefCounted

## The soft-cycle flush as the player reads it: slots 3-5 each get a tab over their
## card; the Slot 5 tab earns a power_cell (`+1 BAT`), the Slot 3 and 4 tabs only
## cycle the belt (`CYCLE`).


static func for_slot(slot_index: int) -> String:
	if ConveyorState.earns_power_cell(slot_index):
		return "+1 BAT"
	if slot_index >= ConveyorState.FIRST_FLUSH_SLOT and slot_index < ConveyorState.POWER_CELL_FLUSH_SLOT:
		return "CYCLE"
	return ""


## The slots that get a tab: 3 to 5, but only those the belt has.
static func tab_slots(conveyor: ConveyorState) -> Array[int]:
	var slots: Array[int] = []
	for slot in range(ConveyorState.FIRST_FLUSH_SLOT, ConveyorState.POWER_CELL_FLUSH_SLOT + 1):
		if conveyor.can_flush(slot):
			slots.append(slot)
	return slots


## A power_cell flush with the wallet already full still cycles, but earns nothing.
static func power_cell_wasted(slot_index: int, conveyor: ConveyorState) -> bool:
	return ConveyorState.earns_power_cell(slot_index) and conveyor.power_cells >= conveyor.max_power_cells


static func hint(slot_index: int) -> String:
	if ConveyorState.earns_power_cell(slot_index):
		return "FLUSH SLOT %d: +1 POWER CELL" % slot_index
	return "FLUSH SLOT %d: CYCLE, NO POWER CELL" % slot_index
