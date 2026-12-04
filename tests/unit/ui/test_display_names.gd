extends GutTest


func test_every_card_gadget_and_module_item_has_a_title():
	for id in ConveyorState.DEFAULT_ORDER:
		assert_ne(DisplayNames.card(id), "", id)
		assert_ne(DisplayNames.card_short(id), "", id)
	for id in Tools.ALL:
		assert_ne(DisplayNames.tool(id), "", id)
		assert_ne(DisplayNames.tool_hint(id), "", id)


func test_titles_match_the_gdd_wording():
	assert_eq(DisplayNames.card(ConveyorState.ID_TOW), "Tow Cable")
	assert_eq(DisplayNames.tool(Tools.MAGNETIC_GRAPPLE), "Magnetic Grapple")
	assert_eq(DisplayNames.card_short(ConveyorState.ID_PROPELLERS), "PRP")
	assert_eq(DisplayNames.card_short(ConveyorState.ID_REBREATHER), "O2")


func test_level_results_read_plainly():
	assert_eq(DisplayNames.level_result(true), "QUOTA MET")
	assert_eq(DisplayNames.level_result(false), "QUOTA MISSED")


func test_every_refusal_reason_reads_as_a_hint():
	for reason in [TurnReport.REASON_DIVE_OVER, TurnReport.REASON_GADGET, TurnReport.REASON_CARD,
			TurnReport.REASON_TARGET, TurnReport.REASON_POWER_CELLS, TurnReport.REASON_FLUSH]:
		assert_ne(DisplayNames.reason(reason), "", reason)
	assert_eq(DisplayNames.reason(TurnReport.REASON_FLUSH), "Only slots 3-5 can be flushed")
	assert_eq(DisplayNames.reason("something unexpected"), "Can't do that now")


func test_every_reward_card_has_a_title_and_detail():
	var cards: Array[RewardCard] = [RewardCard.suit_o2(), RewardCard.suit_power_cell()]
	for id in Tools.ALL:
		cards.append(RewardCard.tool(id))
	for id in ConveyorState.DEFAULT_ORDER:
		cards.append(RewardCard.upgrade(id))
	for card in cards:
		assert_ne(DisplayNames.reward_title(card), "", card.key())
		assert_ne(DisplayNames.reward_detail(card), "", card.key())


func test_gadget_initials_use_each_word_of_the_name():
	assert_eq(DisplayNames.tool_initials(Tools.HYDRO_ANCHOR), "HA")
	assert_eq(DisplayNames.tool_initials(Tools.SPARE_TANK), "ST")
	assert_eq(DisplayNames.tool_initials(Tools.REVERSE_GEAR), "RG")
	assert_eq(DisplayNames.tool_initials(Tools.EMERGENCY_OVERCLOCK), "EO")


func test_every_level_two_card_has_a_plain_title_and_the_locked_effect():
	for id in ConveyorState.DEFAULT_ORDER:
		assert_eq(DisplayNames.card_upgrade(id), DisplayNames.card(id) + " II")
		assert_ne(DisplayNames.card_level_two(id), "")
	assert_eq(DisplayNames.card_level_two(ConveyorState.ID_TOW), "Pull X+2 tiles up, 1 O2 per 2 tiles")
	assert_eq(DisplayNames.card_level_two(ConveyorState.ID_SONAR), "Reveal X+2 tiles; +1 Power Cell on a 4 or 5 dot")
	assert_eq(DisplayNames.card_level_two(ConveyorState.ID_REBREATHER), "+X O2 and skip relic drain next turn")
	assert_eq(DisplayNames.card_level_two(ConveyorState.ID_SALVAGE), "Lift X+2 dots, or drop for +X+2 O2")
	assert_eq(DisplayNames.card_level_two(ConveyorState.ID_PROPELLERS), "Ignore weight: move up to X")


func test_no_card_copy_promises_what_the_locked_rules_do_not_give():
	for id in ConveyorState.DEFAULT_ORDER:
		assert_false(DisplayNames.card_level_two(id).to_lower().contains("winch"))
	assert_false(DisplayNames.card_level_two(ConveyorState.ID_SONAR).to_lower().contains("tool"))
	assert_false(TutorialCoach.TEXT[TutorialCoach.Step.SONAR].to_lower().contains("tool"))


func test_every_card_face_label_fits_a_card_in_the_pixel_font():
	for id in ConveyorState.DEFAULT_ORDER:
		assert_ne(DisplayNames.card_label(id), "", id)
		assert_lte(_text_width(DisplayNames.card_label(id), 8), 44.0, id)


func test_req_card_015_level_two_name_has_suffix():
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_SONAR), "Sonar II")
	assert_eq(DisplayNames.card_upgrade(ConveyorState.ID_TOW), "Tow Cable II")
	for id in ConveyorState.DEFAULT_ORDER:
		assert_true(DisplayNames.card_upgrade(id).ends_with(" II"), id)
		assert_ne(DisplayNames.card_level_two(id), "", id)
	var run := RunState.new()
	assert_true(ScrapTray.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run))
	assert_false(ScrapTray.apply(RewardCard.upgrade(ConveyorState.ID_SONAR), run), "no second upgrade of Sonar")


func test_req_ui_013_every_glossary_name_has_a_tooltip() -> void:
	assert_eq(TileView.TILE_IDS.size(), 12, "the 12 tile types")
	for id in TileView.TILE_IDS:
		var tip := DisplayNames.tip(&"tile", String(id))
		assert_ne(tip.get("title", ""), "", "tile %s has a title" % id)
		assert_ne(tip.get("body", ""), "", "tile %s has a tooltip" % id)
	for id in ConveyorState.DEFAULT_ORDER:
		var tip := DisplayNames.tip(&"card", id)
		assert_ne(tip.get("body", ""), "", "card %s has a tooltip" % id)
	for id in Tools.ALL:
		assert_ne(DisplayNames.tip(&"tool", id).get("body", ""), "", "tool %s has a tooltip" % id)
	for id in DisplayNames.TERMS:
		assert_ne(DisplayNames.tip(&"term", id).get("body", ""), "", "term %s has a tooltip" % id)
	assert_true(DisplayNames.tip(&"tile", "no_such_tile").is_empty())
	assert_true(DisplayNames.TERMS.has("power_cell") and DisplayNames.TERMS.has("lost_loot") and DisplayNames.TERMS.has("bench"))


func _text_width(text: String, size: int) -> float:
	var font := load("res://assets/fonts/Silkscreen-Regular.ttf") as Font
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
