extends GutTest


func test_cards_tiers_and_start_values_match_the_gdd() -> void:
	var content := ContentFactory.real()
	assert_eq(ContentLoader.last_error, "")
	assert_not_null(content)
	assert_eq(content.cards.size(), 5)
	var salvage: GameContent.CardInfo = content.card(&"salvage")
	assert_eq(salvage.default_slot, 3)
	assert_string_contains(salvage.level_one_text, "dots <= X")
	assert_string_contains(salvage.level_two_text, "X+2")
	var propellers: GameContent.CardInfo = content.card(&"propellers")
	assert_eq(propellers.default_slot, 5)
	assert_string_contains(propellers.level_two_text, "Ignore relic weight")
	assert_eq(content.card(&"tow_cable").default_slot, 1)
	assert_eq(content.card(&"rebreather").default_slot, 2)
	assert_eq(content.card(&"sonar").default_slot, 4)
	assert_eq(content.tiers.size(), 5)
	assert_eq(content.tiers[0].points_min, 2)
	assert_eq(content.tiers[0].points_max, 3)
	assert_eq(content.tiers[0].badge_shape, &"circle")
	assert_eq(content.tiers[0].numeral, "I")
	assert_eq(content.tiers[4].points_min, 18)
	assert_eq(content.tiers[4].points_max, 24)
	assert_eq(content.tiers[4].badge_shape, &"star")
	assert_eq(content.max_o2, 25)
	assert_eq(content.backpack_slots, 3)
	assert_eq(content.power_cell_cap, 3)
	assert_eq(content.tool_hand, 3)
	assert_eq(content.belt_size, 5)
	assert_eq(content.default_belt, [&"tow_cable", &"rebreather", &"salvage", &"sonar", &"propellers"])


func test_a_missing_catalog_is_a_load_error() -> void:
	var content := ContentLoader.load_catalog("res://assets/data/missing_catalog.tres")
	assert_null(content)
	assert_string_contains(ContentLoader.last_error, "missing catalog")


func test_a_file_that_is_not_a_catalog_is_a_load_error() -> void:
	var content := ContentLoader.load_catalog("res://src/data/ContentLoader.gd")
	assert_null(content)
	assert_string_contains(ContentLoader.last_error, "not ContentCatalog")
