extends GutTest

## The relic tier badge: one silhouette, colour, numeral and pip count per tier.


func test_the_five_mystery_tiers_each_have_their_own_silhouette_and_colour():
	var shapes := {}
	var colours := {}
	for dots in range(1, 6):
		var badge := TileBadges.for_dots(dots)
		shapes[badge.shape] = true
		colours[badge.colour.to_html(false)] = true
	assert_eq(shapes.size(), 5)
	assert_eq(colours.size(), 5)


func test_a_tier_wears_a_roman_numeral_and_that_many_pips():
	var numerals := ["I", "II", "III", "IV", "V"]
	for dots in range(1, 6):
		var badge := TileBadges.for_dots(dots)
		assert_eq(badge.numeral, numerals[dots - 1])
		assert_eq(badge.pips, dots)
		assert_eq(badge.shape, TileBadges.MYSTERY_SHAPES[dots])


func test_the_numeral_converter_covers_one_to_five_and_nothing_else():
	assert_eq(TileBadges.roman(1), "I")
	assert_eq(TileBadges.roman(4), "IV")
	assert_eq(TileBadges.roman(5), "V")
	assert_eq(TileBadges.roman(0), "")
	assert_eq(TileBadges.roman(6), "")


func test_a_badge_is_ascii_text_so_the_web_build_never_shows_boxes():
	for dots in range(1, 6):
		var numeral := TileBadges.for_dots(dots).numeral
		for i in numeral.length():
			assert_lt(numeral.unicode_at(i), 128)


func test_the_badge_colours_read_against_their_plate_ink():
	for dots in range(1, 6):
		assert_gte(Palette.contrast(TileBadges.for_dots(dots).colour, Palette.token("PARCHMENT_INK")), 3.0)
