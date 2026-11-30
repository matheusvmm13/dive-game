class_name ConveyorState
extends RefCounted

## The 5-slot action conveyor and the battery tokens. Slot indices are 1-based;
## the slot a card sits in is its Strength X (plus batteries spent).

const BASE_MAX_BATTERIES := 3

const ID_TOW := "TowCable"
const ID_REBREATHER := "Rebreather"
const ID_SALVAGE := "Salvage"
const ID_SONAR := "Sonar"
const ID_PROPELLERS := "Propellers"

const DEFAULT_ORDER: Array[String] = [
	ID_TOW, ID_REBREATHER, ID_SALVAGE, ID_SONAR, ID_PROPELLERS,
]

## First tutorial dive only: three cards, with Propellers in Slot 3. Normal play
## always starts from DEFAULT_ORDER.
const TUTORIAL_ORDER: Array[String] = [ID_REBREATHER, ID_SALVAGE, ID_PROPELLERS]

## Second teaching level: Sonar clicks onto Slot 4.
const TUTORIAL_ORDER_SONAR: Array[String] = [ID_REBREATHER, ID_SALVAGE, ID_PROPELLERS, ID_SONAR]

## Only the card in Slot 5 can be flushed; a shorter belt has nothing to flush.
const FLUSH_SLOT := 5

var slots: Array[String] = []
var batteries: int = 0
var max_batteries: int = BASE_MAX_BATTERIES


func reset_to_dive_default(order: Array[String] = DEFAULT_ORDER) -> void:
	slots = order.duplicate()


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


## Flush: the Slot 5 card goes to slot 1 unplayed, for +1 battery.
func flush() -> void:
	play_card(slots.size())
	gain_battery()


func effective_strength(slot_index: int, batteries_spent: int) -> int:
	return slot_index + maxi(batteries_spent, 0)


func gain_battery(amount: int = 1) -> void:
	batteries = mini(batteries + amount, max_batteries)


func can_spend_batteries(amount: int) -> bool:
	return amount >= 0 and amount <= batteries


func try_spend_batteries(amount: int) -> bool:
	if not can_spend_batteries(amount):
		return false
	batteries -= amount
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
	copy.batteries = batteries
	copy.max_batteries = max_batteries
	return copy
