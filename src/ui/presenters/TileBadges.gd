class_name TileBadges
extends RefCounted

## What a trench tile looks like at a glance: a silhouette, a colour, and for relics a
## Roman numeral and that many pips, so no tile depends on colour alone. Scene-free:
## the painter just draws the badge this returns.
##
##   sand                    dune        tan
##   brittle coral           branches    pink
##   ocean current           chevrons    blue (down or up)
##   thermal vent            cone        orange
##   cable snag              loop        black
##   toxic pocket            bubbles     green
##   hidden relic            rock        grey with a white glint (all unopened share this)
##   revealed relic I..V     circle, diamond, triangle, square, star; one colour per
##                           tier, numeral I-V and 1-5 pips
##   abyssal ruin stack      chest       gold, numeral of its highest dot, relic count

enum Shape { DUNE, BRANCH, CHEVRON_DOWN, CHEVRON_UP, CONE, CIRCLE, DIAMOND, TRIANGLE, SQUARE, STAR, CHEST, LOOP, BUBBLE, ROCK, BOX, HAZE }

const MYSTERY_SHAPES := {
	1: Shape.CIRCLE,
	2: Shape.DIAMOND,
	3: Shape.TRIANGLE,
	4: Shape.SQUARE,
	5: Shape.STAR,
}
const ROMAN := ["", "I", "II", "III", "IV", "V"]

const SAND := Color("#D9B878")
const CORAL := Color("#E8509A")
const VENT := Color("#FF7A1A")
const CURRENT := Color("#4CC3F0")
const SNAG := Color("#1A1A1A")
const TOXIC := Color("#3DBB5A")
const STACK := Color("#FFD34D")
const HIDDEN := Color("#8A8F98")
const CASE := Color("#A8B0BC")
const SILT := Color("#6B5A3E")


class Badge:
	var shape: int
	var colour: Color
	## "I".."V" for relics and stacks, empty for terrain.
	var numeral: String = ""
	var pips: int = 0
	## 1 for a current, 0 otherwise.
	var chevrons: int = 0
	## Relics in a ruin stack (0 for everything else).
	var count: int = 0


static func roman(value: int) -> String:
	return ROMAN[value] if value >= 1 and value <= 5 else ""


static func for_cell(cell: TrenchLayout.Cell) -> Badge:
	var badge := Badge.new()
	if cell.is_stack:
		badge.shape = Shape.CHEST
		badge.colour = STACK
		badge.numeral = roman(cell.dots)
		badge.count = cell.treasure_count
	elif cell.has_coral:
		badge.shape = Shape.BRANCH
		badge.colour = CORAL
	elif cell.has_vent:
		badge.shape = Shape.CONE
		badge.colour = VENT
	elif cell.has_cable_snag:
		badge.shape = Shape.LOOP
		badge.colour = SNAG
	elif cell.has_toxic_pocket:
		badge.shape = Shape.BUBBLE
		badge.colour = TOXIC
	elif cell.has_sealed_case:
		badge.shape = Shape.BOX
		badge.colour = CASE
	elif cell.current_dir != 0:
		badge.shape = Shape.CHEVRON_DOWN if cell.current_dir == Direction.DOWN else Shape.CHEVRON_UP
		badge.chevrons = 1
		badge.colour = CURRENT
	elif cell.dots > 0 and not cell.revealed:
		return hidden_relic()
	elif cell.dots > 0:
		return for_dots(cell.dots)
	else:
		badge.shape = Shape.DUNE
		badge.colour = SAND
	return badge


## Shared badge for every unopened relic tile (DECISIONS 0002).
static func hidden_relic() -> Badge:
	var badge := Badge.new()
	badge.shape = Shape.ROCK
	badge.colour = HIDDEN
	return badge


## The badge of a relic of `dots` (1-5), as on a mystery tile or a bench token.
static func for_dots(dots: int) -> Badge:
	var badge := Badge.new()
	badge.shape = MYSTERY_SHAPES[dots]
	badge.colour = Palette.dot_colours()[dots]
	badge.numeral = roman(dots)
	badge.pips = dots
	return badge
