class_name PackPalette
extends RefCounted

## The one palette of the game, read once from the pixels of the Ansimuz packs (see the
## README credits): deep blues from the Super Grotto Escape tileset, sand and crate wood
## from its props, kelp and rock from Underwater Diving's tileset, coral and the diver's
## ember orange from its sprites, gold and danger red from its blasts. UI chrome, tiles
## and painters take their colours from here so the screen reads as one pack.
## `SOURCES` names the PNG each key was read from; a test checks the pixel is there.

const DIVING := "underwater-diving-files/PNG/"
const GROTTO := "sprites/Super Grotto Escape Files/Assets/"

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
const CORAL := Color("#c2355d")
const CORAL_DARK := Color("#6a1951")
const EMBER := Color("#bf5e2a")
const GOLD := Color("#fabd62")
const DANGER := Color("#d14446")
const VIOLET := Color("#7a69df")
const WHITE := Color("#ffffff")

const COLOURS := {
	"ABYSS": ABYSS, "DEEP": DEEP, "WATER": WATER, "SURFACE": SURFACE, "SHINE": SHINE, "ACCENT": ACCENT,
	"FOAM": FOAM, "TWILIGHT": TWILIGHT, "VOID": VOID, "ROCK": ROCK, "ROCK_DARK": ROCK_DARK, "KELP": KELP,
	"KELP_LIGHT": KELP_LIGHT, "SAND": SAND, "SAND_LIGHT": SAND_LIGHT, "SAND_DARK": SAND_DARK, "CORAL": CORAL,
	"CORAL_DARK": CORAL_DARK, "EMBER": EMBER, "GOLD": GOLD, "DANGER": DANGER, "VIOLET": VIOLET, "WHITE": WHITE,
}

## key -> PNG under `assets/` that holds the exact pixel.
const SOURCES := {
	"ABYSS": GROTTO + "Environment/Layers/tileset.png",
	"DEEP": GROTTO + "Environment/Layers/tileset.png",
	"WATER": GROTTO + "Environment/Layers/tileset.png",
	"SURFACE": GROTTO + "Environment/Layers/tileset.png",
	"SHINE": GROTTO + "Environment/Layers/tileset.png",
	"ACCENT": GROTTO + "Fx/Spritesheets/pick-feedback.png",
	"FOAM": GROTTO + "Fx/Spritesheets/pick-feedback.png",
	"TWILIGHT": GROTTO + "Environment/Layers/tileset.png",
	"VOID": GROTTO + "Environment/Layers/back.png",
	"ROCK": DIVING + "environment/tiles.png",
	"ROCK_DARK": DIVING + "environment/tiles.png",
	"KELP": DIVING + "environment/tiles.png",
	"KELP_LIGHT": DIVING + "environment/tiles.png",
	"SAND": GROTTO + "Props/Sprites/crate.png",
	"SAND_LIGHT": GROTTO + "Props/Sprites/crate.png",
	"SAND_DARK": GROTTO + "Props/Sprites/crate.png",
	"CORAL": DIVING + "enemies/fish.png",
	"CORAL_DARK": DIVING + "enemies/fish.png",
	"EMBER": DIVING + "player/player-swiming.png",
	"GOLD": DIVING + "FX/explosion-small.png",
	"DANGER": DIVING + "FX/explosion-small.png",
	"VIOLET": DIVING + "player/player-swiming.png",
	"WHITE": GROTTO + "Fx/Spritesheets/pick-feedback.png",
}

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
