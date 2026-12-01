class_name PackArt
extends RefCounted

## Loads real pixel art from the Ansimuz packs (public domain, see the README credits):
## "Underwater Diving" for the diver's swim / fast / hurt strips, bubbles, the
## cave background, midground, tileset and props; "Super Grotto Escape" for the deep ruin
## caverns, carved stone tiles and pick / blast FX; "Underwater Fantasy" for the seabed.
## Strips are cut into frames and trimmed to one shared box per strip so a loop never
## jitters. Enemy sprites are deliberately not loaded (no enemy actors). Everything is optional: when a sheet is missing, `has()` is false and the
## painters keep their procedural PixelAtlas look. Presentation only, nearest filtering.

## Where the packs live. Tests point it elsewhere to check the fallback.
static var root: String = "res://assets/"

const GROTTO := "sprites/grotto/Assets/"

## name -> [path under root, frame cell (Vector2i.ZERO = a whole image)]
const SHEETS := {
	"player_idle": ["sprites/diving/PNG/player/player-idle.png", Vector2i(80, 80)],
	"player_swim": ["sprites/diving/PNG/player/player-swiming.png", Vector2i(80, 80)],
	"player_fast": ["sprites/diving/PNG/player/player-fast.png", Vector2i(80, 80)],
	"player_rush": ["sprites/diving/PNG/player/player-rush.png", Vector2i(80, 80)],
	"player_hurt": ["sprites/diving/PNG/player/player-hurt.png", Vector2i(80, 80)],
	"bubbles": ["sprites/diving/PNG/FX/bubbles.png", Vector2i(23, 40)],
	"explosion_small": ["sprites/diving/PNG/FX/explosion-small.png", Vector2i(44, 53)],
	"background": ["sprites/diving/PNG/environment/background.png", Vector2i.ZERO],
	"midground": ["sprites/diving/PNG/environment/midground.png", Vector2i.ZERO],
	"tiles": ["sprites/diving/PNG/environment/tiles.png", Vector2i.ZERO],
	"props": ["sprites/diving/PNG/environment/props.png", Vector2i.ZERO],
	"grotto_back": [GROTTO + "Environment/Layers/back.png", Vector2i.ZERO],
	"grotto_far": [GROTTO + "Environment/Layers/far.png", Vector2i.ZERO],
	"grotto_middle": [GROTTO + "Environment/Layers/middle.png", Vector2i.ZERO],
	"grotto_tiles": [GROTTO + "Environment/Layers/tileset.png", Vector2i.ZERO],
	"pick_feedback": [GROTTO + "Fx/Spritesheets/pick-feedback.png", Vector2i(16, 24)],
	"big_explosion": [GROTTO + "Fx/Spritesheets/big-explosion.png", Vector2i(64, 64)],
	"sand": ["sprites/fantasy/Assets/PNG/layers/sand.png", Vector2i.ZERO],
	"seabed": ["sprites/fantasy/Assets/PNG/layers/foregound-merged.png", Vector2i.ZERO],
}

const CELL := 16
## Hand-measured regions of `props.png` (the sheet is not a grid of one-cell props).
const PROPS := {
	"bush": Rect2(434, 332, 46, 51),
	"coral": Rect2(514, 327, 48, 56),
	"seaweed": Rect2(614, 317, 52, 67),
	"pillar": Rect2(432, 41, 92, 229),
	"pillar_moss": Rect2(600, 41, 116, 229),
	"arch": Rect2(752, 70, 245, 186),
}
## Animation speeds in frames per second.
const DIVER_FPS := {"swim": 8.0, "fast": 14.0, "hurt": 12.0}
const FX_FPS := 12.0
## A pale rim round the diver: the pack's navy suit would sink into deep water.
const RIM := Color(0.62, 0.9, 1.0, 0.55)

static var _images: Dictionary = {}
static var _frames: Dictionary = {}
static var _textures: Dictionary = {}
static var _cells: Dictionary = {}


static func reset() -> void:
	_images.clear()
	_frames.clear()
	_textures.clear()
	_cells.clear()


static func names() -> Array[String]:
	var found: Array[String] = []
	for name in SHEETS:
		found.append(name)
	return found


# --- pure image helpers (tested on synthetic images) ----------------------------------

## `image` with every opaque pixel swapped for a step of `ramp` (dark to light) by how bright
## it is within the image: the pack's own shading and texture, in another palette. Alpha stays.
static func recolour(image: Image, ramp: Array[Color]) -> Image:
	var result := image.duplicate() as Image
	if ramp.is_empty():
		return result
	var low := 1.0
	var high := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.0:
				low = minf(low, pixel.get_luminance())
				high = maxf(high, pixel.get_luminance())
	var span := maxf(high - low, 0.0001)
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a <= 0.0:
				continue
			var step := mini(int((pixel.get_luminance() - low) / span * ramp.size()), ramp.size() - 1)
			var swapped := ramp[step]
			swapped.a = pixel.a
			result.set_pixel(x, y, swapped)
	return result

## Cuts `image` into `cell`-sized frames, left to right then top to bottom; a ragged
## edge that does not fill a whole cell is ignored.
static func slice(image: Image, cell: Vector2i) -> Array[Image]:
	var found: Array[Image] = []
	if cell.x <= 0 or cell.y <= 0:
		return found
	for row in image.get_height() / cell.y:
		for column in image.get_width() / cell.x:
			found.append(image.get_region(Rect2i(column * cell.x, row * cell.y, cell.x, cell.y)))
	return found


## The smallest box holding every opaque pixel of every frame (the whole frame if all are blank).
static func union_bounds(frames: Array[Image]) -> Rect2i:
	var box := Rect2i()
	var any := false
	for frame in frames:
		var used := frame.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		box = used if not any else box.merge(used)
		any = true
	if not any:
		return Rect2i(Vector2i.ZERO, frames[0].get_size()) if not frames.is_empty() else Rect2i()
	return box


static func trim_all(frames: Array[Image]) -> Array[Image]:
	var box := union_bounds(frames)
	var trimmed: Array[Image] = []
	for frame in frames:
		trimmed.append(frame.get_region(box))
	return trimmed


# --- loading --------------------------------------------------------------------------

static func has(name: String) -> bool:
	return SHEETS.has(name) and _image(name) != null


static func frame_count(name: String) -> int:
	return _strip(name).size()


## One frame of a strip; the index wraps. Null if the sheet is missing.
static func frame(name: String, index: int) -> Texture2D:
	var strip := _strip(name)
	if strip.is_empty():
		return null
	return strip[posmod(index, strip.size())]


## The decoded sheet image (tile art is cut and recoloured from it), or null if missing.
static func image(name: String) -> Image:
	return _image(name)


## `region` of a sheet as its own image; empty when the sheet is missing or the region is outside it.
static func crop(name: String, region: Rect2i) -> Image:
	var sheet := _image(name)
	if sheet == null or not Rect2i(Vector2i.ZERO, sheet.get_size()).encloses(region):
		return null
	return sheet.get_region(region)


## A whole-image sheet (background, midground, tiles, props), or null.
static func texture(name: String) -> Texture2D:
	if not SHEETS.has(name):
		return null
	if not _textures.has(name):
		var image := _image(name)
		_textures[name] = ImageTexture.create_from_image(image) if image != null else null
	return _textures[name]


## The 16x16 cell at (column, row) of the tileset or props sheet, or null outside it.
static func cell(name: String, column: int, row: int) -> AtlasTexture:
	var sheet := texture(name)
	if sheet == null or column < 0 or row < 0 or (column + 1) * CELL > sheet.get_width() or (row + 1) * CELL > sheet.get_height():
		return null
	var key := "%s:%d:%d" % [name, column, row]
	if not _cells.has(key):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(column * CELL, row * CELL, CELL, CELL)
		_cells[key] = atlas
	return _cells[key]


## Where a named prop sits in the props sheet; an empty rectangle if unknown or missing.
static func prop_region(prop: String) -> Rect2:
	if not PROPS.has(prop) or not has("props"):
		return Rect2()
	return PROPS[prop]


static func _image(name: String) -> Image:
	if not SHEETS.has(name):
		return null
	var path: String = root + SHEETS[name][0]
	if not _images.has(path):
		_images[path] = _load(path)
	return _images[path]


static func _load(path: String) -> Image:
	if ResourceLoader.exists(path):
		var loaded := load(path) as Texture2D
		if loaded != null:
			return loaded.get_image()
	if FileAccess.file_exists(path):
		return Image.load_from_file(path)
	return null


static func _strip(name: String) -> Array[Texture2D]:
	if not _frames.has(name):
		var strip: Array[Texture2D] = []
		var image := _image(name)
		if image != null and SHEETS[name][1] != Vector2i.ZERO:
			for trimmed in trim_all(slice(image, SHEETS[name][1])):
				strip.append(ImageTexture.create_from_image(trimmed))
		_frames[name] = strip
	return _frames[name]


# --- drawing --------------------------------------------------------------------------

## The diver (`pose` swim, fast or hurt) centred on `centre`, facing right; falls back to
## the procedural atlas diver.
static func draw_diver(ci: CanvasItem, centre: Vector2, pose: String, time: float) -> void:
	var name := "player_" + pose
	if frame_count(name) == 0:
		PixelAtlas.draw_diver(ci, centre, int(time * 4.0) % 2)
		return
	var tex := frame(name, int(time * DIVER_FPS.get(pose, 8.0)))
	for step in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_blit(ci, tex, centre + step, false, RIM)
	_blit(ci, tex, centre, false)


## How long a one-shot FX strip plays, in seconds (0 if missing).
static func fx_duration(name: String) -> float:
	return frame_count(name) / FX_FPS


## A one-shot FX (`bubbles`, `explosion_small`) `age` seconds into its
## strip; draws nothing past the end or without the pack.
static func draw_fx(ci: CanvasItem, name: String, centre: Vector2, age: float, tint: Color = Color.WHITE, zoom: int = 1) -> void:
	var count := frame_count(name)
	var index := int(age * FX_FPS)
	if count == 0 or age < 0.0 or index >= count:
		return
	_blit(ci, frame(name, index), centre, false, tint, zoom)


static func _blit(ci: CanvasItem, tex: Texture2D, centre: Vector2, flip: bool, tint: Color = Color.WHITE, zoom: int = 1) -> void:
	var size := tex.get_size() * zoom
	var origin := (centre - size / 2.0).round()
	if not flip and zoom == 1:
		ci.draw_texture(tex, origin, tint)
		return
	if not flip:
		ci.draw_texture_rect(tex, Rect2(origin, size), false, tint)
		return
	ci.draw_texture_rect(tex, Rect2(origin + Vector2(size.x, 0), Vector2(-size.x, size.y)), false, tint)
