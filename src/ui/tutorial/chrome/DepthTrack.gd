class_name DepthTrack
extends Control

## Depth as a slim vertical track beside the oxygen tube: one tick per tile of the
## trench and a marker that sinks as the diver does. The figure is the current depth.

const TOP := 34.0
const FOOT := 44.0

var _depth: int = 0
var _length: int = 1


func _init() -> void:
	custom_minimum_size = Vector2(38, 204)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(depth: int, length: int) -> void:
	_depth = depth
	_length = maxi(length, 1)
	queue_redraw()


func _draw() -> void:
	ChromeStyle.plate(self, Rect2(Vector2.ZERO, size))
	var cx := size.x * 0.5
	ChromeStyle.depth_arrow(self, Vector2(cx, 17.0), UiKit.INK)
	var y0 := TOP
	var y1 := size.y - FOOT
	draw_line(Vector2(cx, y0), Vector2(cx, y1), ChromeStyle.EDGE, 2.0)
	for i in _length + 1:
		var y := lerpf(y0, y1, float(i) / _length)
		draw_line(Vector2(cx - 4, y), Vector2(cx + 4, y), ChromeStyle.EDGE if i % 2 == 0 else ChromeStyle.EDGE_DIM, 1.0)
	var my := lerpf(y0, y1, clampf(float(_depth) / _length, 0.0, 1.0))
	draw_line(Vector2(cx, y0), Vector2(cx, my), UiKit.GOOD, 2.0)
	UiKit.gem(self, Vector2(cx, my), 6.0, UiKit.GOLD)
	UiKit.number_in(self, Rect2(0, size.y - FOOT + 2.0, size.x, 18.0), "%d" % _depth, 16, UiKit.INK)
