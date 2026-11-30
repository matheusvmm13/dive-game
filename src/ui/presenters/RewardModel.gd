class_name RewardModel
extends RefCounted

## Rows for the between-dive Reward Draft screen.


class Row:
	var title: String
	var detail: String


static func rows(draft: Array[RewardCard]) -> Array[Row]:
	var found: Array[Row] = []
	for card in draft:
		var row := Row.new()
		row.title = DisplayNames.reward_title(card)
		row.detail = DisplayNames.reward_detail(card)
		found.append(row)
	return found


## "Surfaced with 12 pts: Rare Gadget or Suit Boost".
static func band_label(points: int) -> String:
	match RewardDraft.band_for(points):
		RewardDraft.Band.COMMON:
			return "Common Gadget"
		RewardDraft.Band.RARE:
			return "Rare Gadget or Suit Boost"
	return "Card Upgrade or Suit Module"
