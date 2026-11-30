class_name ConveyorState
extends RefCounted

const MAX_BATTERIES := 5
const MAX_SPEND_PER_TURN := 2

var slots: Array[String] = []
var batteries: int = 0


func reset_to_dive_default() -> void:
	slots = ["TowCable", "Rebreather", "Salvage", "Sonar", "Propellers"] as Array[String]


func slot_names() -> Array:
	return slots.duplicate()


func play_card(slot_index: int) -> String:
	# Slot indices are 1-based per GDD.
	assert(slot_index >= 1 and slot_index <= slots.size())
	var idx := slot_index - 1
	var played: String = slots[idx]
	var next: Array[String] = [played]
	for i in range(0, idx):
		next.append(slots[i])
	for i in range(idx + 1, slots.size()):
		next.append(slots[i])
	slots = next
	return played


func recycle(slot_index: int, depth: int) -> bool:
	if depth == 0:
		return false
	if slot_index < 2 or slot_index > slots.size():
		return false
	play_card(slot_index)
	batteries = mini(batteries + 1, MAX_BATTERIES)
	return true


func effective_strength(slot_index: int, batteries_spent: int) -> int:
	var spend := clampi(batteries_spent, 0, MAX_SPEND_PER_TURN)
	return slot_index + spend


func try_spend_batteries(amount: int) -> bool:
	if amount < 0 or amount > MAX_SPEND_PER_TURN:
		return false
	if amount > batteries:
		return false
	batteries -= amount
	return true
