class_name BackdropPainter
extends RefCounted

## The full-window background behind the play column: the darkest pack blue, soft depth
## bands that follow the diver down the ramp, and the pack's crystal cave layer scrolling
## slowly under them. Drawn in logical (canvas) pixels scaled by the column's scale so its
## pixels match the game's, with nearest filtering.

const BAND_HEIGHT := 48.0
const BAND_ALPHA := 0.32
const TEXTURE_ALPHA := 0.14
const PARALLAX := 0.12


## The tint of a band `depth` rows down: the depth palette, pulled toward the abyss.
static func band_colour(depth: float) -> Color:
	var tint := DepthPalette.background(roundi(depth)).lerp(PackPalette.ABYSS, 0.35)
	tint.a = BAND_ALPHA
	return tint


## Band rectangles (logical pixels) covering `size`; the band under the middle of the
## screen carries the diver's own depth and each band above or below is one row off.
static func bands(size: Vector2, depth_row: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var shift := fposmod(depth_row * UiMetrics.ROW_HEIGHT * PARALLAX * 2.0, BAND_HEIGHT)
	var count := ceili(size.y / BAND_HEIGHT) + 2
	var middle := count / 2
	for i in count:
		var top := (i - 1) * BAND_HEIGHT - shift
		found.append({"rect": Rect2(0.0, top, size.x, BAND_HEIGHT), "colour": band_colour(depth_row + (i - middle) * 2.0)})
	return found


static func paint(ci: CanvasItem, window: Rect2, scale: float, depth_row: float) -> void:
	ci.draw_rect(window, PackPalette.ABYSS)
	if scale <= 0.0:
		return
	var size := window.size / scale
	ci.draw_set_transform(window.position, 0.0, Vector2(scale, scale))
	for band in bands(size, depth_row):
		ci.draw_rect(band.rect, band.colour)
	_cave(ci, size, depth_row)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _cave(ci: CanvasItem, size: Vector2, depth_row: float) -> void:
	var tex := PackArt.texture("background")
	if tex == null:
		return
	var tile := tex.get_size()
	var scroll := fposmod(depth_row * UiMetrics.ROW_HEIGHT * PARALLAX, tile.y)
	var tint := Color(0.75, 0.9, 1.0, TEXTURE_ALPHA)
	for row in ceili(size.y / tile.y) + 2:
		for column in ceili(size.x / tile.x) + 1:
			ci.draw_texture(tex, Vector2(column * tile.x, row * tile.y - scroll).round(), tint)
