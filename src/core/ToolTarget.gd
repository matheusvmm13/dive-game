class_name ToolTarget
extends RefCounted

## What a tool acts on. Each tool reads only the field it needs.

var slot: int = 0
var treasure: Treasure = null
var tile: TrenchTile = null


static func of_slot(slot_index: int) -> ToolTarget:
	var target := ToolTarget.new()
	target.slot = slot_index
	return target


static func of_treasure(carried_treasure: Treasure) -> ToolTarget:
	var target := ToolTarget.new()
	target.treasure = carried_treasure
	return target


static func of_tile(trench_tile: TrenchTile) -> ToolTarget:
	var target := ToolTarget.new()
	target.tile = trench_tile
	return target
