class_name PackPalette
extends RefCounted

## The one palette of the game, read once from the pixels of the Ansimuz packs (see the
## README credits): deep blues from the Super Grotto Escape tileset along with sand and its wood-brown shade,
## and kelp and rock from Underwater Diving's tileset, the diver's
## ember orange from its sprites, gold and danger red from its blasts. UI chrome, tiles
## and painters take their colours from here so the screen reads as one pack.
## `SOURCES` names the PackArt sheet each key was read from; a test checks the pixel is there.

## The darkest pack blue: the full-window backdrop.
const ABYSS := Color("#002a3e")
const DEEP := Color("#003f5e")
const WATER := Color("#056592")
const SURFACE := Color("#0083b7")
const SHINE := Color("#21b6fb")
const ACCENT := Color("#19bbfb")
const FOAM := Color("#71e9fb")
const TWILIGHT := Color("#233d6d")
## The deep ruin caverns' near-black violet.
const VOID := Color("#151123")
const ROCK := Color("#152627")
const ROCK_DARK := Color("#0d1a20")
const KELP := Color("#265d33")
const KELP_LIGHT := Color("#558c36")
const SAND := Color("#9a7557")
const SAND_LIGHT := Color("#c3a952")
const SAND_DARK := Color("#834b44")
const CORAL := Color("#d1628d")
const CORAL_DARK := Color("#64214d")
const EMBER := Color("#bf5e2a")
const GOLD := Color("#fabd62")
const GOLD_HOT := Color("#ffde42")
const GOLD_PALE := Color("#ffff84")
const DANGER := Color("#d14446")
const VIOLET := Color("#7a69df")
const WHITE := Color("#ffffff")

const COLOURS := {
	"ABYSS": ABYSS, "DEEP": DEEP, "WATER": WATER, "SURFACE": SURFACE, "SHINE": SHINE, "ACCENT": ACCENT,
	"FOAM": FOAM, "TWILIGHT": TWILIGHT, "VOID": VOID, "ROCK": ROCK, "ROCK_DARK": ROCK_DARK, "KELP": KELP,
	"KELP_LIGHT": KELP_LIGHT, "SAND": SAND, "SAND_LIGHT": SAND_LIGHT, "SAND_DARK": SAND_DARK, "CORAL": CORAL,
	"CORAL_DARK": CORAL_DARK, "EMBER": EMBER, "GOLD": GOLD, "GOLD_HOT": GOLD_HOT, "GOLD_PALE": GOLD_PALE, "DANGER": DANGER, "VIOLET": VIOLET, "WHITE": WHITE,
}

## key -> PackArt sheet name holding the exact pixel (paths stay in PackArt).
const SOURCES := {
	"ABYSS": "grotto_tiles", "DEEP": "grotto_tiles", "WATER": "grotto_tiles", "SURFACE": "grotto_tiles",
	"SHINE": "grotto_tiles", "TWILIGHT": "grotto_tiles", "SAND": "grotto_tiles", "SAND_LIGHT": "grotto_tiles",
	"SAND_DARK": "grotto_tiles",
	"ACCENT": "pick_feedback", "FOAM": "pick_feedback", "WHITE": "pick_feedback",
	"VOID": "grotto_back",
	"ROCK": "tiles", "ROCK_DARK": "tiles", "KELP": "tiles", "KELP_LIGHT": "tiles",
	"CORAL": "grotto_middle", "CORAL_DARK": "grotto_middle",
	"EMBER": "player_swim", "VIOLET": "player_swim",
	"GOLD": "explosion_small", "DANGER": "explosion_small",
	"GOLD_HOT": "big_explosion", "GOLD_PALE": "big_explosion",
}

## One pack accent per belt card; its header band is this darkened by `BAND_DARKEN`, so
## white text on the band clears WCAG AA.
const CARD_ACCENTS := {
	ConveyorState.ID_TOW: EMBER,
	ConveyorState.ID_REBREATHER: ACCENT,
	ConveyorState.ID_SALVAGE: KELP_LIGHT,
	ConveyorState.ID_SONAR: VIOLET,
	ConveyorState.ID_PROPELLERS: GOLD,
}
const BAND_DARKEN := 0.55

## Water from the sunlit surface to the abyss.
const DEPTH_RAMP: Array[Color] = [SURFACE, WATER, DEEP, ABYSS]

## [text, background, what it is] for every pairing the in-dive chrome draws.
const TEXT_PAIRS := [
	[WHITE, ABYSS, "white on the abyss"],
	[WHITE, DEEP, "white on deep water plates"],
	[WHITE, WATER, "white on water"],
	[WHITE, TWILIGHT, "white on twilight stone"],
	[GOLD, ABYSS, "gold on the abyss"],
	[GOLD, DEEP, "gold on deep water plates"],
	[ABYSS, SAND_LIGHT, "abyss ink on light sand"],
	[ABYSS, GOLD, "abyss ink on gold"],
	[ABYSS, ACCENT, "abyss ink on the accent"],
	[ABYSS, FOAM, "abyss ink on foam"],
	[WHITE, DANGER, "white on danger red"],
	[FOAM, ABYSS, "foam on the abyss"],
]


static func keys() -> Array:
	return COLOURS.keys()


static func colour(key: String) -> Color:
	return COLOURS[key]
