class_name TileView
extends RefCounted

## What one ledge shows (ART_BIBLE 6): the 64x64 ledge sprite of its stratum, the badge,
## the numeral and pips of a revealed relic, its caption and its tooltip. Built from a
## trench cell and the data of its TileDef. Scenes get this, never the TileDef.

const TILE_DIR := "res://assets/data/tiles/"
const LEDGE_DIR := "res://assets/sprites/ledges/"
const RELIC_DIR := "res://assets/sprites/relics/"
const UI_DIR := "res://assets/sprites/ui/"
const GLYPH_DIR := "res://assets/sprites/glyphs/"
const SPRITE_PX := 64
const TILE_IDS: Array[StringName] = [
	&"empty_sand", &"brittle_coral", &"ocean_current", &"thermal_vent", &"cable_snag", &"silt_cloud",
	&"toxic_pocket", &"sealed_case", &"lost_loot", &"fork", &"hidden_relic", &"revealed_relic",
]

const BADGE_FILES := {
	1: "ui_badge_circle_16.png",
	2: "ui_badge_diamond_16.png",
	3: "ui_badge_triangle_16.png",
	4: "ui_badge_square_16.png",
	5: "ui_badge_star_16.png",
}
const TIER_COLOUR_NAMES := {1: "current", 2: "sage", 3: "amber", 4: "gold", 5: "parchment"}

static var _defs: Dictionary = {}
static var _textures: Dictionary = {}

var tile_id: StringName = &""
var title: String = ""
var body: String = ""
var caption: String = ""
var sprite: Texture2D = null
## Where the character's feet land on the sprite, in sprite pixels.
var stand: Vector2i = Vector2i(32, 20)
var numeral: String = ""
var pips: int = 0
var dots: int = 0
var badge: Texture2D = null
var tier_colour: Color = Color.WHITE
var relic_id: String = ""
var relic_name: String = ""
var relic_sprite: Texture2D = null
var points: int = -1
var is_berth: bool = false
var animated: bool = false
## Idle frames of the ledge (the hidden relic glitters). Empty for still ledges.
var frames: Array[Texture2D] = []
## Row and size of the top face lip bar, in sprite pixels (first opaque row of the sprite).
var lip: Rect2i = Rect2i(8, 18, 48, 2)


static func tile_id_for(cell: TrenchLayout.Cell) -> StringName:
	if cell.row <= 0:
		return &""
	if cell.is_stack:
		return &"lost_loot"
	if cell.has_coral:
		return &"brittle_coral"
	if cell.has_vent:
		return &"thermal_vent"
	if cell.current_dir != 0:
		return &"ocean_current"
	if cell.has_cable_snag:
		return &"cable_snag"
	if cell.has_toxic_pocket:
		return &"toxic_pocket"
	if cell.has_sealed_case:
		return &"sealed_case"
	if cell.has_silt_cloud and not cell.revealed:
		return &"silt_cloud"
	if cell.dots > 0:
		return &"revealed_relic" if cell.revealed else &"hidden_relic"
	if cell.column != TrenchLayout.CENTRE:
		return &"fork"
	return &"empty_sand"


static func for_cell(cell: TrenchLayout.Cell, stratum: StringName = &"shallows") -> TileView:
	var view := TileView.new()
	view.tile_id = &"" if cell == null else tile_id_for(cell)
	if view.tile_id == &"":
		view.is_berth = true
		view.title = "Submarine"
		view.body = "Surface: return here to bank your dive."
		var berth_def: Resource = _def(&"empty_sand")
		if berth_def != null:
			view.stand = berth_def.stand_point
		view.sprite = ledge_texture(&"empty_sand", stratum)
		view.lip = top_edge(view.sprite)
		return view
	var def: Resource = _def(view.tile_id)
	if def != null:
		view.title = def.display_name
		view.body = def.tooltip
		view.stand = def.stand_point
	view.caption = TileLabels.for_cell(cell, true)
	view.sprite = ledge_texture(view.tile_id, stratum)
	view.dots = cell.dots
	view.animated = view.tile_id == &"hidden_relic"
	if view.animated:
		for suffix in ["", "_f02", "_f03", "_f04"]:
			var frame := _load(LEDGE_DIR + "ledge_hidden_relic%s_64.png" % suffix)
			if suffix == "":
				frame = view.sprite
			if frame != null:
				view.frames.append(frame)
	view.lip = top_edge(view.sprite)
	if view.tile_id == &"ocean_current":
		view.body = "Pushes 1 tile %s." % ("down" if cell.current_dir == Direction.DOWN else "up")
	if cell.revealed and cell.dots > 0:
		view.numeral = TileBadges.roman(cell.dots)
		view.pips = cell.dots
		view.badge = ui_texture(BADGE_FILES[clampi(cell.dots, 1, 5)])
		view.tier_colour = Palette.colour(TIER_COLOUR_NAMES[clampi(cell.dots, 1, 5)])
		view.points = cell.points
		view.relic_id = cell.relic_id
		view.relic_name = cell.relic_name
		if cell.relic_id != "":
			view.relic_sprite = _load(RELIC_DIR + "relic_%s_64.png" % cell.relic_id)
		view.body = view.relic_tooltip()
	return view


func relic_tooltip() -> String:
	var pts := "RELIC %d PTS" % points if points >= 0 else "RELIC ? PTS"
	if relic_name != "":
		return "%s. %s" % [relic_name, pts]
	return pts


## First opaque row of a ledge sprite and its opaque span: where the signal lip sits.
static func top_edge(texture: Texture2D) -> Rect2i:
	if texture == null:
		return Rect2i(8, 18, 48, 2)
	var key := "edge|%s" % texture.resource_path
	if _textures.has(key):
		return _textures[key]
	var image := texture.get_image()
	var found := Rect2i(8, 18, 48, 2)
	for y in image.get_height():
		var first := -1
		var last := -1
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				if first < 0:
					first = x
				last = x
		if first >= 0:
			found = Rect2i(first, y, last - first + 1, 2)
			break
	_textures[key] = found
	return found


static func ledge_texture(id: StringName, stratum: StringName) -> Texture2D:
	var base := "ledge_%s_64.png" % id
	if stratum != &"shallows" and stratum != &"":
		var variant := "ledge_%s_%s_64.png" % [id, stratum]
		if ResourceLoader.exists(LEDGE_DIR + variant):
			return _load(LEDGE_DIR + variant)
	return _load(LEDGE_DIR + base)


static func ui_texture(file: String) -> Texture2D:
	return _load(UI_DIR + file)


static func glyph_texture(file: String) -> Texture2D:
	return _load(GLYPH_DIR + file)


static func _def(id: StringName) -> Resource:
	if not _defs.has(id):
		_defs[id] = load(TILE_DIR + "%s.tres" % id)
	return _defs[id]


static func _load(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]
