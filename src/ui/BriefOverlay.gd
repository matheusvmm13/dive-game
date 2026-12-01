class_name BriefOverlay
extends Control

## The level brief: a parchment order slip over the diving screen showing only DEPTH,
## DIVES and QUOTA as large stamps. It reads for about a second or until a tap, then
## slides up toward the gauge. All timing is in LevelBrief; this only draws and relays
## the tap.

const SLIP := Rect2(25, 140, 220, 178)
const ROW_TOP := 40.0
const ROW_PITCH := 44.0
const STAMP_RED := Color("#8A2A20")

var session: GameSession


func setup(game: GameSession) -> void:
	session = game


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if session == null:
		return
	session.brief.tick(delta)
	visible = session.brief.visible
	if visible:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if session != null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		session.brief.tap()


func _draw() -> void:
	if session == null or not session.brief.visible:
		return
	var brief := session.brief
	var slide := brief.slide()
	draw_rect(Rect2(0, 0, 270, 480), Color(0, 0, 0, 0.55 * (1.0 - slide)))
	var lift := Vector2(0, -slide * 150.0)
	var alpha := 1.0 - slide
	var slip := Rect2(SLIP.position + lift, SLIP.size)
	UiKit.parchment(self, slip, UiKit.BRASS_DARK)
	draw_rect(slip.grow(1), Color(UiKit.BRASS_LIGHT, alpha), false, 1.0)
	UiKit.rivet(self, slip.position + Vector2(5, 5))
	UiKit.rivet(self, slip.position + Vector2(slip.size.x - 5, 5))
	UiKit.text(self, slip.position + Vector2(0, 17), "DIVE ORDERS", 8, UiKit.PARCHMENT_INK, slip.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(slip.position + Vector2(14, 24), slip.position + Vector2(slip.size.x - 14, 24), UiKit.BRASS_DARK, 1.0)
	_row(slip, 0, "DEPTH", "%d" % brief.depth)
	_row(slip, 1, "DIVES", "%d" % brief.dives)
	_row(slip, 2, "QUOTA", "%d" % brief.quota)
	UiKit.text(self, slip.position + Vector2(0, slip.size.y - 6), "TAP TO DIVE", 8, UiKit.PARCHMENT_INK, slip.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _row(slip: Rect2, index: int, label: String, value: String) -> void:
	var top := slip.position.y + ROW_TOP + index * ROW_PITCH
	UiKit.text(self, Vector2(slip.position.x + 14, top + 22), label, 8, UiKit.PARCHMENT_INK)
	var stamp := Rect2(slip.position.x + 92, top, 112, 36)
	draw_rect(stamp, STAMP_RED, false, 2.0)
	draw_rect(stamp.grow(-3), Color(STAMP_RED, 0.5), false, 1.0)
	UiKit.number_in(self, stamp, value, 26, UiKit.PARCHMENT_INK)
