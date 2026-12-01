class_name PixelAtlas
extends RefCounted

## The game's chunky pixel sprites, built once from code: a pack-gold submarine, a
## brass-helmet diver, the five relic tiers (pot, rune gem, rune tablet, chest, star
## idol), brittle coral, ocean currents, a thermal vent, an abyssal ruin stack and a
## sand dune. Every sprite is hand-placed pixels with a one pixel pack-rock outline and
## only fully solid or fully clear pixels, drawn with nearest filtering. Painters only
## ask for a sprite by name; no rule or layout lives here.

const OUTLINE := PackPalette.ROCK_DARK

const NAMES: Array[String] = [
	"sub", "diver_0", "diver_1",
	"relic_1", "relic_2", "relic_3", "relic_4", "relic_5",
	"coral", "current_down", "current_up", "current_down_strong", "current_up_strong",
	"vent", "ruin", "sand",
]

const STEEL := PackPalette.SHINE
const STEEL_DARK := PackPalette.WATER
const YELLOW := PackPalette.GOLD
const YELLOW_DARK := PackPalette.EMBER
const YELLOW_LIGHT := PackPalette.GOLD_PALE
const BRASS_HELM := PackPalette.SAND_LIGHT
const GLASS := PackPalette.FOAM
const GLASS_DARK := PackPalette.WATER

static var _images: Dictionary = {}
static var _textures: Dictionary = {}


# --- access ------------------------------------------------------------------------------

static func image(sprite: String) -> Image:
	if not _images.has(sprite):
		_images[sprite] = _build(sprite)
	return _images[sprite]


static func texture(sprite: String) -> Texture2D:
	if not _textures.has(sprite):
		_textures[sprite] = ImageTexture.create_from_image(image(sprite))
	return _textures[sprite]


static func size_of(sprite: String) -> Vector2i:
	return image(sprite).get_size()


static func relic_name(tier: int) -> String:
	return "relic_%d" % clampi(tier, 1, 5)


# --- drawing -----------------------------------------------------------------------------

static func draw_sprite(ci: CanvasItem, sprite: String, centre: Vector2) -> void:
	var size := Vector2(size_of(sprite))
	ci.draw_texture(texture(sprite), (centre - size / 2.0).round())


static func draw_sub(ci: CanvasItem, centre: Vector2) -> void:
	draw_sprite(ci, "sub", centre)


static func draw_diver(ci: CanvasItem, centre: Vector2, frame: int = 0) -> void:
	draw_sprite(ci, "diver_%d" % (frame % 2), centre)


static func draw_relic(ci: CanvasItem, centre: Vector2, tier: int) -> void:
	draw_sprite(ci, relic_name(tier), centre)


static func draw_coral(ci: CanvasItem, centre: Vector2) -> void:
	draw_sprite(ci, "coral", centre)


static func draw_current(ci: CanvasItem, centre: Vector2, down: bool, strong: bool = false) -> void:
	draw_sprite(ci, "current_%s%s" % ["down" if down else "up", "_strong" if strong else ""], centre)


static func draw_vent(ci: CanvasItem, centre: Vector2) -> void:
	draw_sprite(ci, "vent", centre)


static func draw_ruin(ci: CanvasItem, centre: Vector2) -> void:
	draw_sprite(ci, "ruin", centre)


static func draw_sand(ci: CanvasItem, centre: Vector2) -> void:
	draw_sprite(ci, "sand", centre)


# --- sprites -----------------------------------------------------------------------------

static func _build(sprite: String) -> Image:
	match sprite:
		"sub":
			return _sub()
		"diver_0":
			return _diver(0)
		"diver_1":
			return _diver(1)
		"coral":
			return _coral()
		"current_down":
			return _current(true, false)
		"current_up":
			return _current(false, false)
		"current_down_strong":
			return _current(true, true)
		"current_up_strong":
			return _current(false, true)
		"vent":
			return _vent()
		"ruin":
			return _ruin()
		"sand":
			return _sand()
	return _relic(int(sprite.trim_prefix("relic_")))


## Content coordinates start at (0, 0); the image is one pixel bigger all round for the outline.
static func _canvas(width: int, height: int) -> Image:
	var canvas := Image.create(width + 2, height + 2, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	return canvas


static func _px(canvas: Image, x: int, y: int, colour: Color) -> void:
	if x >= 0 and y >= 0 and x + 1 < canvas.get_width() - 1 and y + 1 < canvas.get_height() - 1:
		canvas.set_pixel(x + 1, y + 1, colour)


static func _rect(canvas: Image, x: int, y: int, width: int, height: int, colour: Color) -> void:
	for j in height:
		for i in width:
			_px(canvas, x + i, y + j, colour)


static func _row(canvas: Image, y: int, x0: int, x1: int, colour: Color) -> void:
	_rect(canvas, x0, y, x1 - x0 + 1, 1, colour)


static func _poly(canvas: Image, points: PackedVector2Array, colour: Color) -> void:
	for y in canvas.get_height() - 2:
		for x in canvas.get_width() - 2:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				_px(canvas, x, y, colour)


## Darkens the art already drawn from column `from_x` rightwards.
static func _shade_right(canvas: Image, from_x: int, colour: Color) -> void:
	for y in canvas.get_height():
		for x in range(from_x + 1, canvas.get_width()):
			if canvas.get_pixel(x, y).a > 0.0:
				canvas.set_pixel(x, y, colour)


static func _line(canvas: Image, from: Vector2i, to: Vector2i, colour: Color) -> void:
	var delta := to - from
	var steps := maxi(absi(delta.x), absi(delta.y))
	for i in steps + 1:
		var t := 0.0 if steps == 0 else float(i) / steps
		_px(canvas, roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t)), colour)


## Rings every opaque pixel with the dark outline.
static func _outlined(canvas: Image) -> Image:
	var result := canvas.duplicate() as Image
	for y in canvas.get_height():
		for x in canvas.get_width():
			if canvas.get_pixel(x, y).a > 0.0:
				continue
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var other: Vector2i = Vector2i(x, y) + step
				if other.x >= 0 and other.y >= 0 and other.x < canvas.get_width() and other.y < canvas.get_height() and canvas.get_pixel(other.x, other.y).a > 0.0:
					result.set_pixel(x, y, OUTLINE)
					break
	return result


static func _sub() -> Image:
	var c := _canvas(36, 16)
	for pair in [[6, 6, 29], [7, 3, 32], [8, 1, 34], [9, 1, 34], [10, 1, 34], [11, 1, 34], [12, 3, 32], [13, 6, 29]]:
		_row(c, pair[0], pair[1], pair[2], YELLOW)
	_row(c, 7, 6, 26, YELLOW_LIGHT)
	_row(c, 11, 2, 33, YELLOW_DARK)
	_row(c, 12, 4, 31, YELLOW_DARK)
	_row(c, 13, 7, 28, YELLOW_DARK)
	_row(c, 10, 2, 33, PackPalette.GOLD_HOT)
	_rect(c, 12, 2, 10, 4, YELLOW)
	_rect(c, 12, 5, 10, 1, YELLOW_DARK)
	_rect(c, 14, 3, 6, 2, GLASS)
	_px(c, 14, 3, Color.WHITE)
	_px(c, 19, 4, GLASS_DARK)
	_rect(c, 17, 0, 2, 3, STEEL)
	_rect(c, 17, 0, 5, 1, STEEL)
	_px(c, 21, 1, STEEL_DARK)
	_poly(c, PackedVector2Array([Vector2(1, 4), Vector2(5, 4), Vector2(5, 8), Vector2(1, 8)]), YELLOW_DARK)
	_rect(c, 0, 7, 1, 6, STEEL)
	_px(c, 0, 6, STEEL_DARK)
	_px(c, 0, 13, STEEL_DARK)
	for x in [7, 13, 19, 25]:
		_rect(c, x, 8, 3, 3, GLASS)
		_px(c, x, 8, Color.WHITE)
		_px(c, x + 2, 10, GLASS_DARK)
	_rect(c, 33, 8, 2, 2, PackPalette.GOLD_PALE)
	return _outlined(c)


static func _diver(frame: int) -> Image:
	var c := _canvas(10, 14)
	_rect(c, 0, 4, 3, 6, STEEL)
	_rect(c, 0, 4, 1, 6, STEEL_DARK)
	_px(c, 1, 3, PackPalette.GOLD_HOT)
	_rect(c, 3, 6, 5, 4, YELLOW)
	_rect(c, 3, 6, 1, 4, YELLOW_DARK)
	_row(c, 8, 3, 7, STEEL_DARK)
	_row(c, 9, 3, 7, PackPalette.SAND_DARK)
	_rect(c, 4, 5, 4, 1, STEEL)
	_row(c, 0, 4, 7, BRASS_HELM)
	_rect(c, 3, 1, 6, 3, BRASS_HELM)
	_row(c, 4, 4, 7, BRASS_HELM.darkened(0.25))
	_rect(c, 6, 1, 3, 2, GLASS)
	_px(c, 6, 1, Color.WHITE)
	_px(c, 8, 2, GLASS_DARK)
	_px(c, 4, 1, PackPalette.GOLD_PALE)
	_rect(c, 8, 6, 2, 2, YELLOW_LIGHT)
	_px(c, 3, 5, STEEL_DARK)
	var kick := frame == 0
	_rect(c, 4, 10, 2, 2, YELLOW_DARK)
	_rect(c, 6, 10, 2, 2, YELLOW)
	_rect(c, 2 if kick else 3, 12, 4, 2, YELLOW_DARK.darkened(0.2))
	_rect(c, 6, 12 if kick else 11, 4, 2, YELLOW_DARK.darkened(0.2))
	return _outlined(c)


static func _relic(tier: int) -> Image:
	var tone: Color = UiKit.DOT_COLOURS[clampi(tier, 1, 5)]
	var shade := tone.darkened(0.38)
	var light := tone.lightened(0.55)
	var c := _canvas(10, 10)
	match tier:
		1:
			for pair in [[0, 3, 6, shade], [1, 4, 5, tone], [2, 2, 7, tone], [3, 1, 8, tone], [4, 1, 8, tone], [5, 1, 8, shade], [6, 1, 8, tone], [7, 2, 7, tone], [8, 3, 6, tone], [9, 3, 6, shade]]:
				_row(c, pair[0], pair[1], pair[2], pair[3])
			_rect(c, 7, 3, 2, 4, shade)
			_px(c, 2, 3, light)
			_px(c, 2, 4, light)
			_px(c, 3, 2, light)
		2:
			_poly(c, PackedVector2Array([Vector2(5, 0), Vector2(10, 5), Vector2(5, 10), Vector2(0, 5)]), tone)
			_poly(c, PackedVector2Array([Vector2(5, 0), Vector2(10, 5), Vector2(5, 10)]), shade)
			_poly(c, PackedVector2Array([Vector2(5, 0), Vector2(5, 10), Vector2(0, 5)]), tone)
			_line(c, Vector2i(5, 1), Vector2i(2, 4), light)
			_px(c, 4, 4, light)
		3:
			_poly(c, PackedVector2Array([Vector2(5, 0), Vector2(10, 10), Vector2(0, 10)]), tone)
			_poly(c, PackedVector2Array([Vector2(5, 0), Vector2(10, 10), Vector2(5, 10)]), shade)
			_line(c, Vector2i(4, 3), Vector2i(2, 7), light)
			var rune := tone.darkened(0.7)
			_line(c, Vector2i(5, 5), Vector2i(5, 8), rune)
			_px(c, 4, 7, rune)
			_px(c, 6, 7, rune)
		4:
			_rect(c, 0, 2, 10, 8, tone)
			_rect(c, 0, 2, 10, 3, light.lerp(tone, 0.45))
			_rect(c, 0, 5, 10, 1, shade)
			_rect(c, 0, 7, 10, 3, shade.lerp(tone, 0.4))
			_rect(c, 4, 4, 2, 3, PackPalette.GOLD_HOT)
			_px(c, 4, 5, YELLOW_DARK)
			_rect(c, 0, 2, 1, 8, shade)
			_rect(c, 9, 2, 1, 8, shade)
		_:
			var star := PackedVector2Array()
			for i in 10:
				var angle := -PI / 2.0 + i * PI / 5.0
				star.append(Vector2(5, 5.4) + Vector2(cos(angle), sin(angle)) * (5.2 if i % 2 == 0 else 2.4))
			_poly(c, star, tone)
			_shade_right(c, 6, shade)
			_rect(c, 4, 4, 2, 2, light)
	return _outlined(c)


static func _coral() -> Image:
	var c := _canvas(10, 10)
	var pink := PackPalette.CORAL
	var tip := PackPalette.CORAL.lightened(0.45)
	_rect(c, 2, 8, 6, 2, PackPalette.TWILIGHT)
	_row(c, 8, 2, 7, PackPalette.TWILIGHT.lightened(0.3))
	for stem in [[Vector2i(5, 8), Vector2i(5, 0)], [Vector2i(5, 6), Vector2i(2, 2)], [Vector2i(5, 5), Vector2i(8, 1)], [Vector2i(5, 7), Vector2i(8, 4)]]:
		_line(c, stem[0], stem[1], pink)
		_line(c, stem[0] + Vector2i(1, 0), stem[1] + Vector2i(1, 0), pink.darkened(0.25))
	for end in [Vector2i(5, 0), Vector2i(2, 2), Vector2i(8, 1), Vector2i(8, 4)]:
		_px(c, end.x, end.y, tip)
	return _outlined(c)


static func _current(down: bool, strong: bool) -> Image:
	var c := _canvas(10, 10)
	var tone := PackPalette.WATER.lightened(0.15) if strong else PackPalette.ACCENT
	var light := tone.lightened(0.45)
	var layers := [[0, 4], [5, 4]] if strong else [[1, 7]]
	for layer in layers:
		var top: int = layer[0]
		var depth: int = layer[1]
		var v := PackedVector2Array([Vector2(0, top), Vector2(5, top + depth * 0.65), Vector2(10, top), Vector2(10, top + depth * 0.5), Vector2(5, top + depth), Vector2(0, top + depth * 0.5)])
		if not down:
			for i in v.size():
				v[i].y = 10.0 - v[i].y
		_poly(c, v, tone)
		var edge := top if down else 9 - top
		_line(c, Vector2i(0, edge), Vector2i(4, edge + (2 if down else -2)), light)
	return _outlined(c)


static func _vent() -> Image:
	var c := _canvas(10, 10)
	var rock := PackPalette.SAND_DARK
	_poly(c, PackedVector2Array([Vector2(0, 10), Vector2(3, 3), Vector2(7, 3), Vector2(10, 10)]), rock)
	_poly(c, PackedVector2Array([Vector2(5, 3), Vector2(7, 3), Vector2(10, 10), Vector2(5, 10)]), rock.darkened(0.35))
	_rect(c, 2, 8, 2, 1, rock.lightened(0.25))
	_rect(c, 3, 1, 4, 2, PackPalette.EMBER.lightened(0.15))
	_rect(c, 4, 1, 2, 1, PackPalette.GOLD_HOT)
	_px(c, 5, 4, PackPalette.EMBER.lightened(0.15))
	_px(c, 5, 5, PackPalette.EMBER.lightened(0.15).darkened(0.2))
	return _outlined(c)


static func _ruin() -> Image:
	var c := _canvas(10, 10)
	var stone := PackPalette.TWILIGHT.lightened(0.45)
	_rect(c, 0, 7, 10, 3, stone)
	_rect(c, 0, 9, 10, 1, stone.darkened(0.4))
	_rect(c, 1, 4, 8, 3, stone.lightened(0.1))
	_rect(c, 1, 6, 8, 1, stone.darkened(0.3))
	_rect(c, 2, 1, 6, 3, PackPalette.GOLD_HOT)
	_rect(c, 2, 1, 6, 1, PackPalette.GOLD_PALE)
	_rect(c, 2, 3, 6, 1, YELLOW_DARK)
	_px(c, 4, 2, PackPalette.SAND_DARK.darkened(0.4))
	_px(c, 5, 2, PackPalette.SAND_DARK.darkened(0.4))
	_px(c, 0, 7, stone.lightened(0.3))
	return _outlined(c)


static func _sand() -> Image:
	var c := _canvas(10, 10)
	var tan := PackPalette.SAND_LIGHT
	_poly(c, PackedVector2Array([Vector2(0, 9), Vector2(1.5, 6), Vector2(4, 3.5), Vector2(6.5, 4.5), Vector2(8.5, 7), Vector2(10, 9)]), tan)
	_poly(c, PackedVector2Array([Vector2(6, 5), Vector2(8.5, 7), Vector2(10, 9), Vector2(5, 9)]), tan.darkened(0.22))
	_row(c, 9, 0, 9, tan.darkened(0.3))
	_px(c, 3, 5, tan.lightened(0.35))
	_px(c, 2, 7, tan.darkened(0.3))
	_px(c, 5, 7, tan.darkened(0.35))
	return _outlined(c)
