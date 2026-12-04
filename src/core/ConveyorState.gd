class_name ConveyorState
extends RefCounted

## The BELT_SIZE-slot (5) action conveyor and the power_cell tokens. Slot indices are 1-based;
## the slot a card sits in is its Strength X (plus power_cells spent).

const BELT_SIZE := 5
const BASE_MAX_POWER_CELLS := 3

const ID_TOW: StringName = &"tow_cable"
const ID_REBREATHER: StringName = &"rebreather"
const ID_SALVAGE: StringName = &"salvage"
const ID_SONAR: StringName = &"sonar"
const ID_PROPELLERS: StringName = &"propellers"

const DEFAULT_ORDER: Array[StringName] = [
	ID_TOW, ID_REBREATHER, ID_SALVAGE, ID_SONAR, ID_PROPELLERS,
]

## First tutorial dive only: three cards, with Propellers in Slot 3. Normal play
## always starts from DEFAULT_ORDER.
const TUTORIAL_ORDER: Array[StringName] = [ID_REBREATHER, ID_SALVAGE, ID_PROPELLERS]

## Second teaching level: Sonar clicks onto Slot 4.
const TUTORIAL_ORDER_SONAR: Array[StringName] = [ID_REBREATHER, ID_SALVAGE, ID_PROPELLERS, ID_SONAR]

## Soft-cycle flush: the cards in Slots 3-5 can be flushed to Slot 1 unplayed, but
## only the Slot 5 flush earns a Power Cell (3 and 4 just cycle the belt). Slots
## 1-2 cannot flush; a shorter tutorial belt flushes only the slots it has.
const FIRST_FLUSH_SLOT := 3
const POWER_CELL_FLUSH_SLOT := BELT_SIZE

## The 4-slot belt experiment of the balance milestone (DECISIONS 0008, REQ-BELT-010): the
## sweep sets this to 4 for its second table and back to BELT_SIZE. The game never sets it.
## A 4-slot belt is DEFAULT_ORDER without the Sonar card, and the last slot earns the Power Cell.
static var belt_size: int = BELT_SIZE
const DROPPED_ON_SHORT_BELT: StringName = ID_SONAR

var slots: Array[String] = []
var power_cells: int = 0
var max_power_cells: int = BASE_MAX_POWER_CELLS


static func default_order() -> Array[StringName]:
	if belt_size >= BELT_SIZE:
		return DEFAULT_ORDER
	var order: Array[StringName] = DEFAULT_ORDER.duplicate()
	while order.size() > belt_size and order.has(DROPPED_ON_SHORT_BELT):
		order.erase(DROPPED_ON_SHORT_BELT)
	return order


## The slot whose flush earns a Power Cell: the last one.
static func power_cell_slot() -> int:
	return belt_size


static func strings(ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	return out


func reset_to_dive_default(order: Array = []) -> void:
	var ids: Array = default_order() if order.is_empty() else order
	slots.clear()
	for id in ids:
		slots.append(String(id))


func slot_names() -> Array[String]:
	return slots.duplicate()


## Slides the card in `slot_index` to slot 1; the cards to its left shift right.
func play_card(slot_index: int) -> String:
	assert(slot_index >= 1 and slot_index <= slots.size())
	var index := slot_index - 1
	var played: String = slots[index]
	var next := slots.duplicate()
	next.remove_at(index)
	next.insert(0, played)
	slots = next
	return played


static func earns_power_cell(slot_index: int) -> bool:
	return slot_index == power_cell_slot()


func can_flush(slot_index: int) -> bool:
	return slot_index >= FIRST_FLUSH_SLOT and slot_index <= mini(slots.size(), power_cell_slot())


## Flush: the card in `slot_index` (3-5) goes to Slot 1 unplayed and the cards to its
## left shift right. Slot 5 also gains a power_cell (lost at the cap). Returns false,
## changing nothing, for a slot that cannot flush.
func flush(slot_index: int = -1) -> bool:
	if slot_index < 0:
		slot_index = power_cell_slot()
	if not can_flush(slot_index):
		return false
	play_card(slot_index)
	if earns_power_cell(slot_index):
		gain_power_cell()
	return true


func effective_strength(slot_index: int, power_cells_spent: int) -> int:
	return slot_index + maxi(power_cells_spent, 0)


func gain_power_cell(amount: int = 1) -> void:
	power_cells = mini(power_cells + amount, max_power_cells)


func can_spend_power_cells(amount: int) -> bool:
	return amount >= 0 and amount <= power_cells


func try_spend_power_cells(amount: int) -> bool:
	if not can_spend_power_cells(amount):
		return false
	power_cells -= amount
	return true


## Conveyor Clutch: moves the card in `slot_index` right by `steps`, clamped at
## the last slot; a card already last has nowhere to go.
func slide_right(slot_index: int, steps: int) -> bool:
	if slot_index < 1 or slot_index >= slots.size():
		return false
	var card := slots[slot_index - 1]
	slots.remove_at(slot_index - 1)
	slots.insert(mini(slot_index - 1 + steps, slots.size()), card)
	return true


## Reverse Gear: swap the first and last slots.
func swap_ends() -> void:
	var first := slots[0]
	slots[0] = slots[slots.size() - 1]
	slots[slots.size() - 1] = first


func clone() -> ConveyorState:
	var copy := ConveyorState.new()
	copy.slots = slots.duplicate()
	copy.power_cells = power_cells
	copy.max_power_cells = max_power_cells
	return copy
