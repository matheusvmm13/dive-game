class_name GadgetHand
extends RefCounted

## The player's gadgets: at most LIMIT, kept between dives. Draws (from Sonar or
## a Gadget Cache) arrive as offers: pick up to `keep_count` of the options,
## discarding hand gadgets if the hand would overflow.

const LIMIT := 3


class Offer:
	var options: Array[String]
	var keep_count: int

	func _init(offered: Array[String], keep: int) -> void:
		options = offered
		keep_count = keep


var gadgets: Array[String] = []
var _offers: Array[Offer] = []


func add(gadget_id: String) -> bool:
	if gadgets.size() >= LIMIT:
		return false
	gadgets.append(gadget_id)
	return true


func has(gadget_id: String) -> bool:
	return gadgets.has(gadget_id)


## Burns one copy.
func remove(gadget_id: String) -> bool:
	var index := gadgets.find(gadget_id)
	if index == -1:
		return false
	gadgets.remove_at(index)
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
	if not _distinct_in_range(discard_from_hand, gadgets.size()):
		return false
	if gadgets.size() - discard_from_hand.size() + keep.size() > LIMIT:
		return false
	var doomed := discard_from_hand.duplicate()
	doomed.sort()
	doomed.reverse()
	for index in doomed:
		gadgets.remove_at(index)
	var kept := keep.duplicate()
	kept.sort()
	for index in kept:
		gadgets.append(current.options[index])
	_offers.pop_front()
	return true


func _distinct_in_range(indices: Array[int], size: int) -> bool:
	var seen := {}
	for index in indices:
		if index < 0 or index >= size or seen.has(index):
			return false
		seen[index] = true
	return true


func clone() -> GadgetHand:
	var copy := GadgetHand.new()
	copy.gadgets = gadgets.duplicate()
	for pending in _offers:
		copy._offers.append(Offer.new(pending.options.duplicate(), pending.keep_count))
	return copy
