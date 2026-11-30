extends GutTest


func test_every_card_gadget_and_module_item_has_a_title():
	for id in ConveyorState.DEFAULT_ORDER:
		assert_ne(DisplayNames.card(id), "", id)
		assert_ne(DisplayNames.card_short(id), "", id)
	for id in Gadgets.ALL:
		assert_ne(DisplayNames.gadget(id), "", id)
		assert_ne(DisplayNames.gadget_hint(id), "", id)
	for id in SuitModules.ALL:
		assert_ne(DisplayNames.module(id), "", id)
		assert_ne(DisplayNames.module_effect(id), "", id)


func test_titles_match_the_gdd_wording():
	assert_eq(DisplayNames.card(ConveyorState.ID_TOW), "Tow Cable")
	assert_eq(DisplayNames.gadget(Gadgets.MAGNETIC_GRAPPLE), "Magnetic Grapple")
	assert_eq(DisplayNames.module(SuitModules.TITANIUM_FINS), "Titanium Fins")
	assert_eq(DisplayNames.card_short(ConveyorState.ID_PROPELLERS), "PRP")
	assert_eq(DisplayNames.card_short(ConveyorState.ID_REBREATHER), "O2")


func test_level_two_titles():
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_PROPELLERS), "Twin Turbines")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_TOW), "Power Winch")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_SALVAGE), "Hydraulic Claw")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_REBREATHER), "Closed-Circuit Scrubber")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_SONAR), "Deep-Array Ping")


func test_level_results_read_plainly():
	assert_eq(DisplayNames.level_result(true), "QUOTA MET")
	assert_eq(DisplayNames.level_result(false), "QUOTA MISSED")


func test_every_refusal_reason_reads_as_a_hint():
	for reason in [TurnReport.REASON_DIVE_OVER, TurnReport.REASON_GADGET, TurnReport.REASON_CARD,
			TurnReport.REASON_TARGET, TurnReport.REASON_BATTERIES, TurnReport.REASON_FLUSH]:
		assert_ne(DisplayNames.reason(reason), "", reason)
	assert_eq(DisplayNames.reason(TurnReport.REASON_FLUSH), "Only Slot 5 can be flushed")
	assert_eq(DisplayNames.reason("something unexpected"), "Can't do that now")


func test_every_reward_card_has_a_title_and_detail():
	var cards: Array[RewardCard] = [RewardCard.suit_o2(), RewardCard.suit_battery()]
	for id in Gadgets.ALL:
		cards.append(RewardCard.gadget(id))
	for id in ConveyorState.DEFAULT_ORDER:
		cards.append(RewardCard.upgrade(id))
	for id in SuitModules.ALL:
		cards.append(RewardCard.module(id))
	for card in cards:
		assert_ne(DisplayNames.reward_title(card), "", card.key())
		assert_ne(DisplayNames.reward_detail(card), "", card.key())


func test_gadget_initials_use_each_word_of_the_name():
	assert_eq(DisplayNames.gadget_initials(Gadgets.HYDRO_ANCHOR), "HA")
	assert_eq(DisplayNames.gadget_initials(Gadgets.SPARE_O2_CANISTER), "SOC")
	assert_eq(DisplayNames.gadget_initials(Gadgets.REVERSE_GEAR), "RG")
	assert_eq(DisplayNames.gadget_initials(Gadgets.EMERGENCY_OVERCLOCK), "EO")
