class_name ShaftAtmosphere
extends Control

## Quiet depth cue behind the tile path: a top-lit water column, a few slow soft
## light bands and sparse rising specks. Flat shapes and low alpha, so the tiles and
## the diver stay the highest-contrast thing in the shaft.

const BAND_COUNT := 3
const SPECK_COUNT := 8
const BAND_COLOUR := Color(0.55, 0.85, 1.0, 0.07)
const SPECK_COLOUR := Color(0.75, 0.95, 1.0, 0.45)
const TOP_COLOUR := Color(0.10, 0.30, 0.50, 0.55)
const BOTTOM_COLOUR := Color(0.0, 0.02, 0.06, 0.0)

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([TOP_COLOUR, TOP_COLOUR, BOTTOM_COLOUR, BOTTOM_COLOUR]))
	for i in BAND_COUNT:
		var drift := sin(_time * 0.22 + float(i) * 2.1) * w * 0.05
		var x0 := w * (0.14 + 0.30 * float(i)) + drift
		var band_w := w * (0.10 + 0.03 * float(i % 2))
		var skew := h * 0.35
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + skew, 0), Vector2(x0 + skew + band_w, 0),
			Vector2(x0 + band_w, h), Vector2(x0, h)]), BAND_COLOUR)
	for i in SPECK_COUNT:
		var lane := UiKit.noise(i * 11 + 5)
		var rise := fposmod(UiKit.noise(i * 7 + 3) - _time * (0.03 + 0.02 * UiKit.noise(i * 3 + 1)), 1.0)
		var px := floorf(w * (0.06 + 0.88 * lane) + sin(_time * 0.7 + float(i)) * 4.0)
		draw_rect(Rect2(px, floorf(h * rise), 3, 3), SPECK_COLOUR)
