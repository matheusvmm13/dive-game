class_name TileTextures
extends RefCounted

## The 16x16 material squares the trench tiles are built from. Each is cut out of the pack
## Underwater Diving sheets through PackArt (the pebbled ground and mossy rock of its
## tileset, the carved pillar and arch stone and the coral of its props) and recoloured through a PackPalette ramp, so the surface texture is
## the pack's own and every kind reads by material first. A few variants per kind keep a
## long tile from tiling visibly. Without the pack a plain palette-and-grain square stands in.

const SIZE := 16
const VARIANTS := 4

enum Kind { SAND, RELIC, CORAL, VENT, CURRENT, STACK, WALL }

static var _images: Dictionary = {}
static var _textures: Dictionary = {}


static func reset() -> void:
	_images.clear()
	_textures.clear()


## Dark-to-light colours a kind's source texture is mapped onto.
static func ramp(kind: int) -> Array[Color]:
	match kind:
		Kind.SAND:
			return [PackPalette.SAND_DARK, PackPalette.SAND, PackPalette.SAND, PackPalette.SAND, PackPalette.SAND_LIGHT]
		Kind.RELIC:
			return [PackPalette.ABYSS, PackPalette.DEEP, PackPalette.WATER]
		Kind.CORAL:
			return [PackPalette.VOID, PackPalette.CORAL_DARK, PackPalette.CORAL_DARK, PackPalette.CORAL]
		Kind.VENT:
			return [PackPalette.ROCK_DARK, PackPalette.ROCK_DARK, PackPalette.SAND_DARK, PackPalette.EMBER]
		Kind.CURRENT:
			return [PackPalette.ABYSS, PackPalette.TWILIGHT, PackPalette.TWILIGHT, PackPalette.WATER]
		Kind.STACK:
			return [PackPalette.ROCK_DARK, PackPalette.DEEP, PackPalette.DEEP, PackPalette.DEEP, PackPalette.SAND_DARK]
	return [PackPalette.ROCK_DARK, PackPalette.ROCK_DARK, PackPalette.ROCK, PackPalette.ROCK]


## The PackArt sheet and the 16x16 cut-outs of it, one per variant.
static func source(kind: int) -> Dictionary:
	match kind:
		Kind.SAND:
			return {"sheet": "tiles", "rects": [Rect2i(16, 136, 16, 16), Rect2i(48, 140, 16, 16), Rect2i(96, 138, 16, 16), Rect2i(136, 142, 16, 16)]}
		Kind.RELIC:
			return {"sheet": "props", "rects": [Rect2i(444, 168, 16, 16), Rect2i(460, 184, 16, 16), Rect2i(476, 168, 16, 16), Rect2i(492, 200, 16, 16)]}
		Kind.STACK:
			return {"sheet": "props", "rects": [Rect2i(764, 120, 16, 16), Rect2i(768, 152, 16, 16), Rect2i(764, 184, 16, 16), Rect2i(768, 216, 16, 16)]}
		Kind.CORAL:
			return {"sheet": "tiles", "rects": _row(Vector2i(24, 140), 4, 32, 0)}
		Kind.VENT:
			return {"sheet": "tiles", "rects": _row(Vector2i(24, 156), 4, 32, 0)}
		Kind.CURRENT:
			return {"sheet": "tiles", "rects": _row(Vector2i(32, 148), 4, 28, 0)}
	return {"sheet": "tiles", "rects": _row(Vector2i(24, 148), 4, 32, 0)}


## Where the coral prop's branches are cut from, for the overlay on coral squares.
static func coral_overlay_rects() -> Array[Rect2i]:
	return [Rect2i(522, 330, 16, 16), Rect2i(536, 334, 16, 16), Rect2i(526, 346, 16, 16), Rect2i(540, 350, 16, 16)]


static func texture(kind: int, variant: int) -> Texture2D:
	var key := "%d:%d" % [kind, posmod(variant, VARIANTS)]
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(image(kind, variant))
	return _textures[key]


static func image(kind: int, variant: int) -> Image:
	var key := "%d:%d" % [kind, posmod(variant, VARIANTS)]
	if not _images.has(key):
		_images[key] = _build(kind, posmod(variant, VARIANTS))
	return _images[key]


static func _build(kind: int, variant: int) -> Image:
	var spec := source(kind)
	var rects: Array = spec.rects
	var cut := PackArt.crop(spec.sheet, rects[variant % rects.size()])
	if cut == null:
		return _fallback(kind, variant)
	var tile := PackArt.recolour(cut, ramp(kind))
	tile.convert(Image.FORMAT_RGBA8)
	_fill_gaps(tile, ramp(kind)[ramp(kind).size() / 2])
	if kind == Kind.CORAL:
		_overlay(tile, PackArt.crop("props", coral_overlay_rects()[variant]), PackPalette.CORAL_DARK, PackPalette.CORAL)
	return tile


## Transparent pixels in a cut-out (sprite edges) become the ramp's middle colour so every
## square is solid.
static func _fill_gaps(tile: Image, colour: Color) -> void:
	for y in tile.get_height():
		for x in tile.get_width():
			if tile.get_pixel(x, y).a < 1.0:
				tile.set_pixel(x, y, colour)


## Lays the opaque pixels of `overlay` (a prop crop) over `tile` in one colour.
static func _overlay(tile: Image, overlay: Image, dark: Color, light: Color) -> void:
	if overlay == null:
		return
	for y in mini(overlay.get_height(), tile.get_height()):
		for x in mini(overlay.get_width(), tile.get_width()):
			if overlay.get_pixel(x, y).a > 0.5:
				tile.set_pixel(x, y, light if overlay.get_pixel(x, y).get_luminance() > 0.12 else dark)


## A plain square in the ramp's colours with a little grain, for a missing pack.
static func _fallback(kind: int, variant: int) -> Image:
	var colours := ramp(kind)
	var tile := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	tile.fill(colours[1])
	for i in 28:
		var x := int(UiKit.noise(kind * 91 + variant * 17 + i * 3) * SIZE)
		var y := int(UiKit.noise(kind * 53 + variant * 29 + i * 5 + 1) * SIZE)
		tile.set_pixel(x, y, colours[0] if i % 2 == 0 else colours[colours.size() - 1])
	return tile


static func _row(start: Vector2i, count: int, step_x: int, step_y: int) -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	for i in count:
		rects.append(Rect2i(start.x + i * step_x, start.y + (i % 2) * step_y, SIZE, SIZE))
	return rects
