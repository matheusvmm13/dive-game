class_name ToolHand
extends RefCounted

## The player's tools: at most LIMIT, kept between dives. Draws (from Sonar or
## a Tool Cache) arrive as offers: pick up to `keep_count` of the options,
## discarding hand tools if the hand would overflow.

const LIMIT := 3


class Offer:
	var options: Array[String]
	var keep_count: int

	func _init(offered: Array[String], keep: int) -> void:
		options = offered
		keep_count = keep


var tools: Array[String] = []
var _offers: Array[Offer] = []


func add(tool_id: String) -> bool:
	if tools.size() >= LIMIT:
		return false
	tools.append(tool_id)
	return true


func has(tool_id: String) -> bool:
	return tools.has(tool_id)


## Burns one copy.
func remove(tool_id: String) -> bool:
	var index := tools.find(tool_id)
	if index == -1:
		return false
	tools.remove_at(index)
	return true


func offer(options: Array[String], keep_count: int) -> void:
	_offers.append(Offer.new(options, keep_count))


func has_pending_offer() -> bool:
	return not _offers.is_empty()


func pending_offer_count() -> int:
	return _offers.size()


func current_offer() -> Array[String]:
	return _offers[0].options if not _offers.is_empty() else ([] as Array[String])


func current_keep_count() -> int:
	return _offers[0].keep_count if not _offers.is_empty() else 0


## Resolves the oldest offer. A refused choice leaves it open.
func choose(keep: Array[int], discard_from_hand: Array[int] = []) -> bool:
	if _offers.is_empty():
		return false
	var current := _offers[0]
	if keep.size() > current.keep_count or not _distinct_in_range(keep, current.options.size()):
		return false
	if not _distinct_in_range(discard_from_hand, tools.size()):
		return false
	if tools.size() - discard_from_hand.size() + keep.size() > LIMIT:
		return false
	var doomed := discard_from_hand.duplicate()
	doomed.sort()
	doomed.reverse()
	for index in doomed:
		tools.remove_at(index)
	var kept := keep.duplicate()
	kept.sort()
	for index in kept:
		tools.append(current.options[index])
	_offers.pop_front()
	return true


func _distinct_in_range(indices: Array[int], size: int) -> bool:
	var seen := {}
	for index in indices:
		if index < 0 or index >= size or seen.has(index):
			return false
		seen[index] = true
	return true


func clone() -> ToolHand:
	var copy := ToolHand.new()
	copy.tools = tools.duplicate()
	for pending in _offers:
		copy._offers.append(Offer.new(pending.options.duplicate(), pending.keep_count))
	return copy
