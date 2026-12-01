class_name GadgetTarget
extends RefCounted

## What a gadget acts on. Each gadget reads only the field it needs.

var slot: int = 0
var treasure: Treasure = null
var tile: TrenchTile = null


static func of_slot(slot_index: int) -> GadgetTarget:
	var target := GadgetTarget.new()
	target.slot = slot_index
	return target


static func of_treasure(carried_treasure: Treasure) -> GadgetTarget:
	var target := GadgetTarget.new()
	target.treasure = carried_treasure
	return target


static func of_tile(trench_tile: TrenchTile) -> GadgetTarget:
	var target := GadgetTarget.new()
	target.tile = trench_tile
	return target
