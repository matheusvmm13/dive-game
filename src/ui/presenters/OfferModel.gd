class_name OfferModel
extends RefCounted

## The "you drew gadgets" dialog: tap options to keep (up to the offered
## number) and, when the hand would overflow, tap hand gadgets to discard.

var session: GameSession
var options: Array[String]
var keep_limit: int
var hand: Array[String]
var kept: Array[int] = []
var discarded: Array[int] = []


func _init(game: GameSession) -> void:
	session = game
	options = game.pending_offer()
	keep_limit = game.run.state.hand.current_keep_count()
	hand = game.run.state.hand.gadgets.duplicate()


func toggle_keep(option_index: int) -> bool:
	if option_index < 0 or option_index >= options.size():
		return false
	if kept.has(option_index):
		kept.erase(option_index)
		return true
	if kept.size() >= keep_limit:
		return false
	kept.append(option_index)
	return true


func toggle_discard(hand_index: int) -> bool:
	if hand_index < 0 or hand_index >= hand.size():
		return false
	if discarded.has(hand_index):
		discarded.erase(hand_index)
	else:
		discarded.append(hand_index)
	return true


func can_finish() -> bool:
	return hand.size() - discarded.size() + kept.size() <= GadgetHand.LIMIT


func finish() -> bool:
	return can_finish() and session.choose_offer(kept, discarded)
