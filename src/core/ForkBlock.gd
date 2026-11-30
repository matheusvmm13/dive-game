class_name ForkBlock
extends RefCounted

## Two parallel lanes between a split row and the merge. Lanes may differ in
## length after a collapse, which is what turns the shorter one into a shortcut.

const LEFT := 0
const RIGHT := 1

var left: Array[TrenchTile]
var right: Array[TrenchTile]


func _init(left_lane: Array[TrenchTile], right_lane: Array[TrenchTile]) -> void:
	left = left_lane
	right = right_lane


func lane(index: int) -> Array[TrenchTile]:
	return right if index == RIGHT else left


func clone() -> ForkBlock:
	var left_copy: Array[TrenchTile] = []
	for tile in left:
		left_copy.append(tile.clone())
	var right_copy: Array[TrenchTile] = []
	for tile in right:
		right_copy.append(tile.clone())
	return ForkBlock.new(left_copy, right_copy)
