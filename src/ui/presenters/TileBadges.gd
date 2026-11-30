class_name TileBadges
extends RefCounted

## What a trench tile looks like at a glance: a silhouette, a colour, and for relics a
## Roman numeral and that many pips, so no tile depends on colour alone. Scene-free:
## the painter just draws the badge this returns.
##
##   sand                    dune        tan
##   brittle coral           branches    pink
##   ocean current           chevrons    blue (down or up; a second chevron and a
##                                       deeper blue for the strong lesson current)
##   thermal vent            cone        orange
##   mystery I..V            circle, diamond, hexagon, octagon, star; one colour per
##                           tier, numeral I-V and 1-5 pips
##   abyssal ruin stack      chest       gold, numeral of its highest dot, relic count

enum Shape { DUNE, BRANCH, CHEVRON_DOWN, CHEVRON_UP, CONE, CIRCLE, DIAMOND, HEXAGON, OCTAGON, STAR, CHEST }

const MYSTERY_SHAPES := {
	1: Shape.CIRCLE,
	2: Shape.DIAMOND,
	3: Shape.HEXAGON,
	4: Shape.OCTAGON,
	5: Shape.STAR,
}
const ROMAN := ["", "I", "II", "III", "IV", "V"]

const SAND := Color("#D9B878")
const CORAL := Color("#E8509A")
const VENT := Color("#FF7A1A")
const CURRENT := Color("#4CC3F0")
const CURRENT_STRONG := Color("#2F6FE0")
const STACK := Color("#FFD34D")


class Badge:
	var shape: int
	var colour: Color
	## "I".."V" for relics and stacks, empty for terrain.
	var numeral: String = ""
	var pips: int = 0
	## 1 for a current, 2 for a strong one, 0 otherwise.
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
	elif cell.current_dir != 0:
		badge.shape = Shape.CHEVRON_DOWN if cell.current_dir == Direction.DOWN else Shape.CHEVRON_UP
		badge.chevrons = 2 if cell.current_strength > 1 else 1
		badge.colour = CURRENT_STRONG if cell.current_strength > 1 else CURRENT
	elif cell.dots > 0:
		badge.shape = MYSTERY_SHAPES[cell.dots]
		badge.colour = UiKit.DOT_COLOURS[cell.dots]
		badge.numeral = roman(cell.dots)
		badge.pips = cell.dots
	else:
		badge.shape = Shape.DUNE
		badge.colour = SAND
	return badge
