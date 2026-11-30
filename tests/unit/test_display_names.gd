extends GutTest


func test_every_card_gadget_and_gear_item_has_a_title():
	for id in ConveyorState.DEFAULT_ORDER:
		assert_ne(DisplayNames.card(id), "", id)
		assert_ne(DisplayNames.card_short(id), "", id)
	for id in Gadgets.ALL:
		assert_ne(DisplayNames.gadget(id), "", id)
		assert_ne(DisplayNames.gadget_hint(id), "", id)
	for id in PassiveGear.COSTS:
		assert_ne(DisplayNames.gear(id), "", id)
		assert_ne(DisplayNames.gear_effect(id), "", id)


func test_titles_match_the_gdd_wording():
	assert_eq(DisplayNames.card(ConveyorState.ID_TOW), "Tow Cable")
	assert_eq(DisplayNames.gadget(Gadgets.MAGNETIC_GRAPPLE), "Magnetic Grapple")
	assert_eq(DisplayNames.gear(PassiveGear.AUX_O2_TANK), "Aux O2 Tank")
	assert_eq(DisplayNames.card_short(ConveyorState.ID_PROPELLERS), "PRP")
	assert_eq(DisplayNames.card_short(ConveyorState.ID_REBREATHER), "O2")


func test_level_two_titles():
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_PROPELLERS), "Twin Turbines")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_TOW), "Power Winch")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_SALVAGE), "Hydraulic Claw")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_REBREATHER), "Closed-Circuit Scrubber")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_SONAR), "Deep-Array Ping")


func test_quota_and_outcome_titles():
	assert_eq(DisplayNames.quota(Quota.GOLD), "GOLD")
	assert_eq(DisplayNames.quota(Quota.DEFEAT), "QUOTA MISSED")


func test_every_refusal_reason_reads_as_a_hint():
	for reason in [TurnReport.REASON_DIVE_OVER, TurnReport.REASON_SUBMARINE_LOCK, TurnReport.REASON_GADGET, TurnReport.REASON_CARD, TurnReport.REASON_TARGET]:
		assert_ne(DisplayNames.reason(reason), "", reason)
	assert_eq(DisplayNames.reason(TurnReport.REASON_SUBMARINE_LOCK), "At the sub: dive with Propellers")
	assert_eq(DisplayNames.reason("something unexpected"), "Can't do that now")


func test_gadget_initials_use_each_word_of_the_name():
	assert_eq(DisplayNames.gadget_initials(Gadgets.HYDRO_ANCHOR), "HA")
	assert_eq(DisplayNames.gadget_initials(Gadgets.SPARE_O2_CANISTER), "SOC")
	assert_eq(DisplayNames.gadget_initials(Gadgets.REVERSE_GEAR), "RG")
	assert_eq(DisplayNames.gadget_initials(Gadgets.EMERGENCY_OVERCLOCK), "EO")
