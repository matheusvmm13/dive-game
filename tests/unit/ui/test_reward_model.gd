extends GutTest


func test_each_reward_card_becomes_a_titled_row():
	var cards: Array[RewardCard] = [RewardCard.suit_o2(), RewardCard.gadget(Gadgets.REVERSE_GEAR), RewardCard.upgrade(ConveyorState.ID_TOW)]
	var rows := RewardModel.rows(cards)
	assert_eq(rows.size(), 3)
	assert_eq(rows[0].title, "Oxygen Tank +3")
	assert_eq(rows[1].title, "Reverse Gear")
	assert_eq(rows[2].title, "Tow Cable II")
	assert_eq(rows[2].detail, "Pull X+2 tiles up, 1 O2 per 2 tiles")


func test_the_band_label_tells_the_player_what_this_draft_can_hold():
	assert_eq(RewardModel.band_label(5), "Common Gadget")
	assert_eq(RewardModel.band_label(8), "Rare Gadget or Suit Boost")
	assert_eq(RewardModel.band_label(16), "Card Upgrade or Suit Module")
