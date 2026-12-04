extends GutTest

const Factory := preload("res://tests/support/trench_factory.gd")


func _badge(spec: String, depth: int = 1) -> TileBadges.Badge:
	return TileBadges.for_cell(TrenchLayout.cells(Factory.dive(spec, 0))[depth - 1])


func _stack_badge() -> TileBadges.Badge:
	var dive := Factory.dive("..", 0)
	var loot: Array[Treasure] = [Treasure.of_dots(2, 5), Treasure.of_dots(4, 13)]
	dive.trench.deposit_lost_loot(loot)
	return TileBadges.for_cell(TrenchLayout.cells(dive)[1])


func _current_up() -> TileBadges.Badge:
	return _badge("<")


func _snag() -> TileBadges.Badge:
	var dive := Factory.dive(".", 0)
	var tile := dive.trench.tile_at(1)
	tile.empty_sand = false
	tile.has_cable_snag = true
	return TileBadges.for_cell(TrenchLayout.cells(dive)[0])


func _toxic() -> TileBadges.Badge:
	var dive := Factory.dive(".", 0)
	var tile := dive.trench.tile_at(1)
	tile.empty_sand = false
	tile.has_toxic_pocket = true
	return TileBadges.for_cell(TrenchLayout.cells(dive)[0])


func _revealed(spec: String) -> TileBadges.Badge:
	var dive := Factory.dive(spec, 0)
	dive.trench.tile_at(1).revealed = true
	return TileBadges.for_cell(TrenchLayout.cells(dive)[0])


func _every_kind() -> Dictionary:
	return {
		"sand": _badge("."), "coral": _badge("c"), "vent": _badge("v"),
		"current_down": _badge(">"), "current_up": _current_up(),
		"snag": _snag(), "toxic": _toxic(), "hidden": _badge("3"),
		"mystery_1": _revealed("1"), "mystery_2": _revealed("2"), "mystery_3": _revealed("3"),
		"mystery_4": _revealed("4"), "mystery_5": _revealed("5"), "stack": _stack_badge(),
	}


func test_no_two_tile_kinds_share_both_a_silhouette_and_a_colour():
	var seen := {}
	for kind in _every_kind():
		var badge: TileBadges.Badge = _every_kind()[kind]
		var key := "%d|%s" % [badge.shape, badge.colour.to_html(false)]
		assert_false(seen.has(key), "%s looks like %s" % [kind, seen.get(key, "")])
		seen[key] = kind


func test_every_kind_differs_from_every_other_by_silhouette_or_colour_and_most_by_both():
	var kinds := _every_kind()
	var names := kinds.keys()
	var both := 0
	var pairs := 0
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: TileBadges.Badge = kinds[names[i]]
			var b: TileBadges.Badge = kinds[names[j]]
			assert_true(a.shape != b.shape or a.colour != b.colour, "%s vs %s" % [names[i], names[j]])
			pairs += 1
			if a.shape != b.shape and a.colour != b.colour:
				both += 1
	assert_gt(float(both) / pairs, 0.7, "silhouette and colour mostly vary together, so colour is never the only cue")


func test_mystery_tiles_wear_a_roman_numeral_and_that_many_pips():
	var numerals := ["I", "II", "III", "IV", "V"]
	for dots in range(1, 6):
		var badge := _revealed(str(dots))
		assert_eq(badge.numeral, numerals[dots - 1])
		assert_eq(badge.pips, dots)
		assert_eq(badge.shape, TileBadges.MYSTERY_SHAPES[dots])


func test_the_five_mystery_tiers_each_have_their_own_silhouette_and_colour():
	var shapes := {}
	var colours := {}
	for dots in range(1, 6):
		var badge := _revealed(str(dots))
		shapes[badge.shape] = true
		colours[badge.colour.to_html(false)] = true
	assert_eq(shapes.size(), 5)
	assert_eq(colours.size(), 5)


func test_req_ui_006_hidden_relics_share_one_badge():
	var shapes := {}
	var colours := {}
	for dots in range(1, 6):
		var badge := _badge(str(dots))
		shapes[badge.shape] = true
		colours[badge.colour.to_html(false)] = true
		assert_eq(badge.numeral, "")
		assert_eq(badge.pips, 0)
	assert_eq(shapes.size(), 1)
	assert_eq(colours.size(), 1)
	assert_eq(_badge("1").shape, TileBadges.Shape.ROCK)


func test_terrain_has_no_numeral_and_no_pips():
	for spec in [".", "c", "v", ">", "<"]:
		var badge := _badge(spec)
		assert_eq(badge.numeral, "", spec)
		assert_eq(badge.pips, 0, spec)


func test_each_terrain_has_its_own_silhouette():
	assert_eq(_badge(".").shape, TileBadges.Shape.DUNE)
	assert_eq(_badge("c").shape, TileBadges.Shape.BRANCH)
	assert_eq(_badge("v").shape, TileBadges.Shape.CONE)
	assert_eq(_badge(">").shape, TileBadges.Shape.CHEVRON_DOWN)
	assert_eq(_current_up().shape, TileBadges.Shape.CHEVRON_UP)
	assert_eq(_stack_badge().shape, TileBadges.Shape.CHEST)


func test_a_current_wears_one_chevron():
	assert_eq(_badge(">").chevrons, 1)
	assert_eq(_badge("1").chevrons, 0)


func test_cable_snag_and_toxic_pocket_have_their_own_silhouettes():
	assert_eq(_snag().shape, TileBadges.Shape.LOOP)
	assert_eq(_toxic().shape, TileBadges.Shape.BUBBLE)


func test_a_ruin_stack_shows_the_numeral_of_its_highest_dot_and_its_relic_count():
	var badge := _stack_badge()
	assert_eq(badge.numeral, "IV")
	assert_eq(badge.count, 2)
	assert_eq(badge.pips, 0)


func test_the_numeral_converter_covers_one_to_five_and_nothing_else():
	assert_eq(TileBadges.roman(1), "I")
	assert_eq(TileBadges.roman(4), "IV")
	assert_eq(TileBadges.roman(5), "V")
	assert_eq(TileBadges.roman(0), "")
	assert_eq(TileBadges.roman(6), "")


func test_a_badge_is_ascii_text_so_the_web_build_never_shows_boxes():
	for badge in _every_kind().values():
		for i in badge.numeral.length():
			assert_lt(badge.numeral.unicode_at(i), 128)


func test_the_badge_colours_read_against_their_plate_ink():
	for badge in _every_kind().values():
		assert_gte(Palette.contrast(badge.colour, Palette.token("PARCHMENT_INK")) if badge.numeral != "" else 4.5, 3.0)


func test_revealing_a_tile_swaps_the_shared_hidden_badge_for_its_tier():
	var dive := Factory.dive("3", 0)
	var hidden := TileBadges.for_cell(TrenchLayout.cells(dive)[0])
	assert_eq(hidden.shape, TileBadges.Shape.ROCK)
	dive.trench.tile_at(1).revealed = true
	var shown := TileBadges.for_cell(TrenchLayout.cells(dive)[0])
	assert_eq(shown.shape, TileBadges.MYSTERY_SHAPES[3])
	assert_eq(shown.numeral, "III")


func test_a_relic_badge_by_dots_matches_the_revealed_mystery_tile_badge():
	for dots in range(1, 6):
		var by_dots := TileBadges.for_dots(dots)
		var by_cell := _revealed(str(dots))
		assert_eq([by_dots.shape, by_dots.colour, by_dots.numeral, by_dots.pips], [by_cell.shape, by_cell.colour, by_cell.numeral, by_cell.pips])
