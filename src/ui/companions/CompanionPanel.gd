class_name CompanionPanel
extends Control

## Base of the two desktop side panels. A panel is drawn in its own logical pixels and
## scaled by the shell with the playfield (nearest), so brass, text and badges stay on
## the same pixel grid as the game. Panels are read-only mirrors: no input, no rules.

var session: GameSession
var _time: float = 0.0


func setup(game: GameSession) -> void:
	session = game


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if session == null:
		return
	UiKit.brass_frame(self, Rect2(Vector2(1, 1), size - Vector2(2, 2)), UiKit.PANEL)
	_paint(Rect2(Vector2(6, 6), size - Vector2(12, 12)))


## Subclasses draw inside `inner`, the area within the brass frame.
func _paint(_inner: Rect2) -> void:
	pass


func _heading(at: Vector2, label: String, width: float) -> float:
	UiKit.text(self, at, label, 8, UiKit.GOLD)
	draw_rect(Rect2(at.x, at.y + 3, width, 1), Color(UiKit.BRASS, 0.7))
	return at.y + 12.0
