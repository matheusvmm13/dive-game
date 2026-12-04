class_name TileBadges
extends RefCounted

## The badge of a relic tier: a silhouette, a colour, a Roman numeral and that many pips, so no
## tier depends on colour alone. Scene-free; the bench rows carry it.

enum Shape { CIRCLE, DIAMOND, TRIANGLE, SQUARE, STAR }

const MYSTERY_SHAPES := {
	1: Shape.CIRCLE,
	2: Shape.DIAMOND,
	3: Shape.TRIANGLE,
	4: Shape.SQUARE,
	5: Shape.STAR,
}
const ROMAN := ["", "I", "II", "III", "IV", "V"]


class Badge:
	var shape: int
	var colour: Color
	## "I".."V" for relics and stacks, empty for terrain.
	var numeral: String = ""
	var pips: int = 0


static func roman(value: int) -> String:
	return ROMAN[value] if value >= 1 and value <= 5 else ""


## The badge of a relic of `dots` (1-5), as on a mystery tile or a bench token.
static func for_dots(dots: int) -> Badge:
	var badge := Badge.new()
	badge.shape = MYSTERY_SHAPES[dots]
	badge.colour = Palette.dot_colours()[dots]
	badge.numeral = roman(dots)
	badge.pips = dots
	return badge
