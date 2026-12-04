class_name ConvoyCard
extends Button

## One action card riding the belt: a chunky pod with the card's drawn icon, its power
## as the big figure and a dim caption. The selected pod lifts and rings gold; a pod
## the lesson has not unlocked dims. Everything is drawn here, so the button keeps one
## stable rect for the coach spotlight.

const LIFT := 8.0
const BODY_RADIUS := 9

var card_id: String = ""
var slot: int = 0
var power: int = 0
var grows_to: int = 0
## Power the carried weight takes off Propellers (Level I); 0 for every other card.
var penalty: int = 0
var level: int = 1
var selected: bool = false
var permitted: bool = true

var _time: float = 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	text = ""
	var none := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state_name, none)


func set_card(id: String, new_slot: int, new_power: int, new_grows_to: int, new_level: int, is_selected: bool, is_permitted: bool, new_penalty: int = 0) -> void:
	card_id = id
	slot = new_slot
	power = new_power
	grows_to = new_grows_to
	penalty = new_penalty
	level = new_level
	selected = is_selected
	permitted = is_permitted
	tooltip_text = DisplayNames.card(id)
	if penalty > 0:
		tooltip_text += ": slot %d, -%d carried weight, moves %d" % [slot, penalty, power]
	set_process(selected)
	queue_redraw()


## The pod as drawn (lifted when selected), in screen space, for the coach spotlight.
func get_body_global_rect() -> Rect2:
	var lift := LIFT if selected else 0.0
	return Rect2(global_position + Vector2(0, LIFT - lift), Vector2(size.x, size.y - LIFT))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if card_id == "":
		return
	var accent: Color = UiKit.CARD_COLOURS.get(card_id, UiKit.BRASS)
	var lift := LIFT if selected else (3.0 if is_hovered() and permitted else 0.0)
	var body := Rect2(0, LIFT - lift, size.x, size.y - LIFT)
	var alpha := 1.0 if permitted else 0.45
	var fill := accent.darkened(0.42 if selected else 0.62)
	var edge := UiKit.GOLD if (selected or level >= RunState.LEVEL_II) else accent.lightened(0.1)
	if selected:
		ChromeStyle.rounded(self, body.grow(4), Color(UiKit.GOLD, 0.22), BODY_RADIUS + 3)
	ChromeStyle.rounded(self, body, Color(fill, alpha), BODY_RADIUS, Color(edge, alpha), 3 if selected else 2)
	var art := Rect2(body.position + Vector2(10, 6), Vector2(body.size.x - 20, 30))
	ChromeStyle.rounded(self, art, Color(0, 0, 0, 0.30 * alpha), 6)
	CardArt.paint(self, card_id, art, Color(accent.lightened(0.5), alpha), _time if selected else 0.35, selected)
	var figure_colour := Color(Color.WHITE if selected else UiKit.INK, alpha)
	UiKit.number_in(self, Rect2(body.position.x, body.position.y + 37, body.size.x, 22), "%d" % power, 20, figure_colour)
	UiKit.text_in(self, Rect2(body.position.x, body.end.y - 12, body.size.x, 10), DisplayNames.card_label(card_id), 8, Color(UiKit.DIM, alpha))
	if level >= RunState.LEVEL_II:
		ChromeStyle.rounded(self, Rect2(body.end.x - 22, body.position.y + 3, 18, 12), UiKit.GOLD, 4)
		UiKit.number_in(self, Rect2(body.end.x - 22, body.position.y + 3, 18, 12), "II", 9, UiKit.PARCHMENT_INK)
	if penalty > 0:
		var weight := Rect2(body.end.x - 32, body.position.y + 3, 28, 13)
		ChromeStyle.rounded(self, weight, Color(0, 0, 0, 0.6), 5, Color(UiKit.BAD, 0.9), 1)
		UiKit.number_in(self, weight, "-%d" % penalty, 9, UiKit.BAD)
	if grows_to > 0:
		var chip := Rect2(body.position.x + 4, body.position.y + 3, 30, 13)
		ChromeStyle.rounded(self, chip, Color(0, 0, 0, 0.6), 5, Color(UiKit.GOOD, 0.8), 1)
		UiKit.number_in(self, chip, "%d>%d" % [slot, grows_to], 9, UiKit.GOOD)
