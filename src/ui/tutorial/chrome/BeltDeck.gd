class_name BeltDeck
extends Control

## The convoy belt the action cards ride on: a slim steel slab with a lit top lip, a
## groove of chevrons drifting right (the way cards slide and grow), and a roller
## at each end. Drawn behind the cards, it only ever animates; it takes no input.

const SPEED := 26.0
const PERIOD := 22.0
const ROLLER_R := 15.0

const STEEL := Color("#1A2A36")
const STEEL_LIP := Color("#3F6275")
const GROOVE := Color("#0C1822")
const CHEVRON := Color("#2F6F7A")

var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 38)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var body := Rect2(ROLLER_R, 4, size.x - ROLLER_R * 2.0, size.y - 8)
	ChromeStyle.rounded(self, body.grow_individual(0, 3, 0, 3), Color(0, 0, 0, 0.35), 7)
	ChromeStyle.rounded(self, body, STEEL, 6, ChromeStyle.EDGE_DIM, 1)
	draw_rect(Rect2(body.position.x + 6, body.position.y + 1, body.size.x - 12, 2), STEEL_LIP)
	var groove := Rect2(body.position.x + 8, body.position.y + 12, body.size.x - 16, body.size.y - 20)
	ChromeStyle.rounded(self, groove, GROOVE, 3)
	var drift := fposmod(_time * SPEED, PERIOD)
	var count := int(groove.size.x / PERIOD) + 2
	for i in count:
		var x := groove.position.x + i * PERIOD + drift - PERIOD
		if x < groove.position.x + 3.0 or x > groove.end.x - 7.0:
			continue
		var mid := groove.position.y + groove.size.y * 0.5
		var h := groove.size.y * 0.5 - 2.0
		draw_polyline(PackedVector2Array([Vector2(x, mid - h), Vector2(x + 4, mid), Vector2(x, mid + h)]), CHEVRON, 1.5)
	var cy := size.y * 0.5
	_roller(Vector2(ROLLER_R, cy), _time * 2.4)
	_roller(Vector2(size.x - ROLLER_R, cy), _time * 2.4)


func _roller(c: Vector2, angle: float) -> void:
	draw_circle(c, ROLLER_R - 2.0, STEEL)
	draw_arc(c, ROLLER_R - 2.0, 0.0, TAU, 28, STEEL_LIP, 1.5)
	draw_circle(c, 4.0, GROOVE)
	for i in 4:
		var a := angle + i * TAU * 0.25
		draw_line(c + Vector2(cos(a), sin(a)) * 5.0, c + Vector2(cos(a), sin(a)) * (ROLLER_R - 5.0), ChromeStyle.EDGE, 2.0)
