class_name ContentCatalog
extends Resource

## Every content file, so the loader never scans a folder.

@export var cards: Array[CardDef] = []
@export var tools: Array[ToolDef] = []
@export var relics: Array[RelicDef] = []
@export var tiers: TierTable
@export var tiles: Array[TileDef] = []
@export var chunks: Array[ChunkDef] = []
@export var zone_odds: ZoneOddsTable
@export var strata: Array[StratumDef] = []
@export var start_values: StartValues
@export var sfx: Array[SfxDef] = []
