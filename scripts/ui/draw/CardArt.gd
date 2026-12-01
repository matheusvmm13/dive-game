class_name CardArt
extends RefCounted

## The drawn icon on each action card (no emoji or font glyphs, so it survives the
## Web export): propeller blades, a tow hook, a breathing tank, a salvage claw and
## sonar rings. `active` cards animate.


## How much a card colour is darkened for its header band (cream text sits on it).
const BAND_DARKEN := 0.5


static func paint(ci: CanvasItem, card_id: String, area: Rect2, colour: Color, time: float, active: bool) -> void:
	var c := area.get_center()
	match card_id:
		ConveyorState.ID_PROPELLERS:
			_propeller(ci, c, colour, time * (9.0 if active else 1.2))
		ConveyorState.ID_TOW:
			_hook(ci, c, colour)
		ConveyorState.ID_REBREATHER:
			_tank(ci, c, colour, time)
		ConveyorState.ID_SALVAGE:
			_claw(ci, c, colour, time if active else 0.0)
		ConveyorState.ID_SONAR:
			_sonar(ci, c, colour, time)


static func _propeller(ci: CanvasItem, c: Vector2, colour: Color, angle: float) -> void:
	for i in 3:
		var a := angle + i * TAU / 3.0
		var tip := c + Vector2(cos(a), sin(a)) * 11.0
		var side := Vector2(-sin(a), cos(a)) * 3.5
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * 4.0 + side, tip, c + Vector2(cos(a), sin(a)) * 4.0 - side]), colour)
	ci.draw_circle(c, 3.0, colour.darkened(0.4))
	ci.draw_circle(c, 1.2, colour.lightened(0.5))


static func _hook(ci: CanvasItem, c: Vector2, colour: Color) -> void:
	ci.draw_line(c + Vector2(0, -13), c + Vector2(0, 2), colour, 2.0)
	ci.draw_arc(c + Vector2(4, 2), 4.5, PI, TAU * 0.8, 10, colour, 2.0)
	ci.draw_rect(Rect2(c.x - 3, c.y - 15, 6, 3), colour.darkened(0.3))


static func _tank(ci: CanvasItem, c: Vector2, colour: Color, time: float) -> void:
	ci.draw_rect(Rect2(c.x - 6, c.y - 8, 12, 17), colour)
	ci.draw_rect(Rect2(c.x - 3, c.y - 12, 6, 4), colour.darkened(0.35))
	ci.draw_rect(Rect2(c.x - 4, c.y - 5, 3, 11), colour.lightened(0.45))
	for i in 2:
		var t := fposmod(time * 0.8 + i * 0.5, 1.0)
		ci.draw_circle(c + Vector2(7 + sin(t * 7.0) * 1.5, -8 - t * 8.0), 1.6 - t, Color(1, 1, 1, 1.0 - t))


static func _claw(ci: CanvasItem, c: Vector2, colour: Color, time: float) -> void:
	var open := 0.5 + 0.35 * sin(time * 6.0)
	ci.draw_rect(Rect2(c.x - 3, c.y - 12, 6, 7), colour.darkened(0.3))
	ci.draw_arc(c + Vector2(-5, -3), 8.0, PI * (0.1 + open * 0.1), PI * 0.62, 8, colour, 2.0)
	ci.draw_arc(c + Vector2(5, -3), 8.0, PI * 0.38, PI * (0.9 - open * 0.1), 8, colour, 2.0)


static func _sonar(ci: CanvasItem, c: Vector2, colour: Color, time: float) -> void:
	ci.draw_circle(c, 2.0, colour.lightened(0.5))
	for i in 3:
		var t := fposmod(time * 0.7 + i / 3.0, 1.0)
		ci.draw_arc(c, 3.0 + t * 11.0, 0.0, TAU, 20, Color(colour.lightened(0.4), 1.0 - t), 1.5)
