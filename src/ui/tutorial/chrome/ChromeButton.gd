class_name ChromeButton
extends Button

## One quiet icon button for the chrome: a rounded glass chip with a drawn glyph in
## place of a text label. `kind` picks the glyph; `figure` is the one small number or
## letter group a few of them carry (a stack count, the battery spend, gadget initials).

enum Kind { EMPTY, RELIC, BOLT, GADGET, CHECK, CROSS, CYCLE, BOLT_FLUSH }

@export var kind: Kind = Kind.EMPTY
var figure: String = ""
var tint: Color = UiKit.GOLD
var pips: int = 0
var is_active: bool = false
var stacked: bool = false
var struck: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	text = ""
	var none := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state_name, none)


func set_look(new_kind: Kind, new_tint: Color = UiKit.GOLD, new_figure: String = "", active: bool = false, new_pips: int = 0, is_stack: bool = false) -> void:
	kind = new_kind
	tint = new_tint
	figure = new_figure
	is_active = active
	pips = new_pips
	stacked = is_stack
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var live := not disabled
	var edge := ChromeStyle.EDGE_DIM
	var fill := ChromeStyle.PLATE
	if is_active:
		edge = UiKit.GOLD
		fill = Color(UiKit.ACTIVE_FILL, 0.9)
	elif live and kind != Kind.EMPTY:
		edge = Color(tint, 0.75)
		if is_hovered():
			fill = ChromeStyle.PLATE_SOLID.lightened(0.12)
	ChromeStyle.rounded(self, rect, fill, 6, edge, 1)
	var c := rect.get_center()
	match kind:
		Kind.EMPTY:
			draw_circle(c, 2.0, ChromeStyle.EDGE_DIM)
		Kind.RELIC:
			_relic(c)
		Kind.BOLT:
			_bolt_with_figure(c, live)
		Kind.GADGET:
			UiKit.text_in(self, rect, figure, 8, UiKit.INK if live else UiKit.DIM)
		Kind.CHECK:
			ChromeStyle.check(self, c, UiKit.GOOD)
		Kind.CROSS:
			ChromeStyle.cross(self, c, UiKit.BAD)
		Kind.CYCLE:
			ChromeStyle.cycle(self, c, tint)
		Kind.BOLT_FLUSH:
			UiKit.bolt(self, c + Vector2(-5, 0), 6.5, tint)
			UiKit.number_in(self, Rect2(c.x + 1, 0, 14, size.y), "+1", 9, tint)
	if struck:
		draw_line(rect.position + Vector2(5, size.y - 4), rect.end - Vector2(5, 4), Color(UiKit.WARN, 0.8), 1.0)


func _relic(c: Vector2) -> void:
	UiKit.gem(self, c + Vector2(0, -3 if pips > 0 else 0), 8.0, tint)
	for i in pips:
		var x := c.x + (i - (pips - 1) * 0.5) * 5.0
		draw_rect(Rect2(x - 1, c.y + 9.0, 2, 2), tint.lightened(0.3))
	if stacked and figure != "":
		UiKit.number_outlined(self, Vector2(size.x - UiKit.number_width(figure, 10) - 3, size.y - 3), figure, 10, UiKit.INK, Color(0, 0, 0, 0.8))


func _bolt_with_figure(c: Vector2, live: bool) -> void:
	var ink := UiKit.GOLD if live else UiKit.DIM
	UiKit.bolt(self, c + Vector2(-8, 0), 6.5, ink)
	UiKit.number_in(self, Rect2(c.x - 1, 0, 14, size.y), figure, 11, UiKit.INK if live else UiKit.DIM)
