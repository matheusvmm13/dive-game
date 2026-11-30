class_name ConveyorState
extends RefCounted

## Pure conveyor + battery wallet. Slot indices are 1-based (GDD).

const MAX_BATTERIES := 5
const MAX_SPEND_PER_TURN := 2

const ID_TOW := "TowCable"
const ID_REBREATHER := "Rebreather"
const ID_SALVAGE := "Salvage"
const ID_SONAR := "Sonar"
const ID_PROPELLERS := "Propellers"

const DEFAULT_ORDER: Array[String] = [
	ID_TOW, ID_REBREATHER, ID_SALVAGE, ID_SONAR, ID_PROPELLERS,
]

var slots: Array[String] = []
var batteries: int = 0


func reset_to_dive_default() -> void:
	slots = DEFAULT_ORDER.duplicate()


func slot_names() -> Array[String]:
	return slots.duplicate()


func play_card(slot_index: int) -> String:
	assert(slot_index >= 1 and slot_index <= slots.size())
	var idx := slot_index - 1
	var played: String = slots[idx]
	var next := slots.duplicate()
	next.remove_at(idx)
	next.insert(0, played)
	slots = next
	return played


## Swaps the cards in `slot_index` and the slot after it (Conveyor Nudge).
func swap_adjacent(slot_index: int) -> bool:
	if slot_index < 1 or slot_index >= slots.size():
		return false
	var card := slots[slot_index - 1]
	slots[slot_index - 1] = slots[slot_index]
	slots[slot_index] = card
	return true


## Conveyor Clutch: moves the card in `slot_index` right by `steps` (clamped at
## the last slot); the cards it passes shift left. A card already in the last
## slot has nowhere to go, so that is refused.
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


func recycle(slot_index: int, depth: int) -> bool:
	if depth == 0 or slot_index < 2 or slot_index > slots.size():
		return false
	play_card(slot_index)
	gain_battery()
	return true


func gain_battery() -> void:
	batteries = mini(batteries + 1, MAX_BATTERIES)


func effective_strength(slot_index: int, batteries_spent: int) -> int:
	return slot_index + clampi(batteries_spent, 0, MAX_SPEND_PER_TURN)


func can_spend_batteries(amount: int) -> bool:
	return amount >= 0 and amount <= MAX_SPEND_PER_TURN and amount <= batteries


func try_spend_batteries(amount: int) -> bool:
	if not can_spend_batteries(amount):
		return false
	batteries -= amount
	return true


func clone() -> ConveyorState:
	var copy := ConveyorState.new()
	copy.slots = slots.duplicate()
	copy.batteries = batteries
	return copy
