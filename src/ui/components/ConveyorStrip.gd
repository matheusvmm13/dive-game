class_name ConveyorStrip
extends Control

## The deck conveyor (ART_BIBLE 7): up to 5 `Cartridge` scenes riding the belt, a hatch on
## the deck under Slots 3 to 5 (the Slot 5 hatch has a lamp for +1 Power Cell), and the
## confirm, cancel and salvage-mode buttons. Input is click and keys; there is no drag.

signal card_tapped(slot: int)
signal flush_tapped(slot: int)
signal confirm_tapped
signal cancel_tapped
signal mode_tapped
signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden
signal card_arrived

const CARD_SIZE := 80.0
const CARD_GAP := 10.0
const CARD_TOP := 28.0
const LIFT_SELECTED := 8.0
const DECK_SPEED := 26.0
const DECK_PERIOD := 16.0
const HATCH_CLOSED := preload("res://assets/sprites/ui/ui_hatch_closed_32.png")
const HATCH_OPEN := preload("res://assets/sprites/ui/ui_hatch_open_32.png")
const SLIDE_SECONDS := 0.3
const ARC_SECONDS := 0.35

@onready var deck_track: TextureRect = $BeltDeck/Track
@onready var cards: Control = $Cards
@onready var hatches: Control = $Hatches
@onready var lamp: TextureRect = $Hatches/Hatch5/Lamp
@onready var mode_button: Button = $ModeButton
@onready var confirm_button: Button = $ConfirmButton
@onready var cancel_button: Button = $CancelButton

var _session: GameSession
var _clock: float = 0.0
var _animating: bool = false
var _count: int = 5
var _tween: Tween = null
var _side_tweens: Array[Tween] = []


func _ready() -> void:
	confirm_button.pressed.connect(func() -> void: confirm_tapped.emit())
	cancel_button.pressed.connect(func() -> void: cancel_tapped.emit())
	mode_button.pressed.connect(func() -> void: mode_tapped.emit())
	for index in cards.get_child_count():
		var cartridge := cards.get_child(index) as Cartridge
		var slot := index + 1
		cartridge.pressed.connect(func() -> void: card_tapped.emit(slot))
		cartridge.hover_started.connect(_on_card_hover)
		cartridge.hover_ended.connect(func() -> void: tip_hidden.emit())
	for hatch: TextureButton in hatches.get_children():
		var slot := int(String(hatch.name).substr(5))
		hatch.pressed.connect(func() -> void: flush_tapped.emit(slot))
		hatch.mouse_entered.connect(func() -> void: _on_hatch_hover(slot))
		hatch.mouse_exited.connect(func() -> void: tip_hidden.emit())


func bind(session: GameSession) -> void:
	_session = session
	refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not MotionSetting.enabled:
		return
	_clock += delta
	deck_track.position.x = -fposmod(_clock * DECK_SPEED, DECK_PERIOD)


func refresh() -> void:
	if _session == null or not is_node_ready():
		return
	var planner := _session.planner
	var conveyor := _session.resolver().conveyor
	_count = planner.display_slots().size()
	for index in cards.get_child_count():
		var cartridge := cards.get_child(index) as Cartridge
		var slot := index + 1
		cartridge.visible = slot <= _count
		if cartridge.visible:
			cartridge.set_view(CardView.for_slot(_session, slot))
	var can_flush := _session.tutorial.permits_flush()
	for hatch: TextureButton in hatches.get_children():
		var slot := int(String(hatch.name).substr(5))
		hatch.visible = can_flush and slot <= _count and conveyor.can_flush(slot)
		var open := planner.flushing and planner.slot == slot
		hatch.texture_normal = HATCH_OPEN if open else HATCH_CLOSED
		hatch.modulate = Color(1, 1, 1, 0.6) if FlushLabels.power_cell_wasted(slot, conveyor) else Color.WHITE
	lamp.visible = ConveyorState.earns_power_cell(ConveyorState.POWER_CELL_FLUSH_SLOT) \
		and not FlushLabels.power_cell_wasted(ConveyorState.POWER_CELL_FLUSH_SLOT, conveyor)
	var mode_text := TapRouter.mode_label(_session)
	mode_button.visible = mode_text != ""
	mode_button.text = mode_text
	confirm_button.visible = planner.is_confirmable()
	cancel_button.visible = planner.has_selection()
	_place_cards()


## Power printed on the cartridge in `slot`: what it will do, after Power Cells and, for
## Propellers, after the carried weight.
func card_power(slot: int) -> int:
	var cartridge := cards.get_child(slot - 1) as Cartridge
	return cartridge.view.power if cartridge.view != null else 0


func get_slot_global_rect(slot: int) -> Rect2:
	if slot >= 1 and slot <= cards.get_child_count():
		var cartridge := cards.get_child(slot - 1) as Cartridge
		return Rect2(cartridge.global_position, cartridge.size)
	return get_global_rect()


## The belt after a turn: the played cartridge (now in Slot 1) rose out of `played_slot`,
## arced to the character at `target` (global), dropped on Slot 1, and the cartridges to
## its left slid right on the rollers. Motion off: the cartridges are already in place.
func play_turn(played_slot: int, target: Vector2, flushed: bool) -> void:
	if not MotionSetting.enabled or played_slot < 1 or played_slot > _count:
		card_arrived.emit()
		return
	_stop_tweens()
	_animating = true
	var played := cards.get_child(0) as Cartridge
	var from := _base(played_slot)
	var home := _base(1)
	var aim := target - global_position - Vector2(CARD_SIZE, CARD_SIZE) * 0.5
	played.position = from
	played.pivot_offset = Vector2(CARD_SIZE, CARD_SIZE) * 0.5
	for slot in range(2, played_slot + 1):
		(cards.get_child(slot - 1) as Cartridge).position = _base(slot - 1)
	_tween = create_tween()
	_tween.tween_property(played, "position:y", from.y - 18.0, 0.1).set_ease(Tween.EASE_OUT)
	if not flushed:
		var lifted := Vector2(from.x, from.y - 18.0)
		_tween.tween_method(func(t: float) -> void:
			played.position = lifted.lerp(aim, t) + Vector2(0, -40.0 * 4.0 * t * (1.0 - t))
			played.scale = Vector2.ONE * lerpf(1.0, 0.4, t), 0.0, 1.0, ARC_SECONDS).set_trans(Tween.TRANS_SINE)
		_tween.tween_callback(func() -> void:
			played.visible = false
			card_arrived.emit())
		_tween.tween_interval(0.08)
		_tween.tween_callback(func() -> void:
			played.scale = Vector2.ONE
			played.position = home + Vector2(0, -26.0)
			played.visible = true)
	else:
		_tween.tween_callback(func() -> void: card_arrived.emit())
	_tween.tween_property(played, "position", home, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_bounce_all)
	for slot in range(2, played_slot + 1):
		var card := cards.get_child(slot - 1) as Cartridge
		var slide := create_tween()
		_side_tweens.append(slide)
		slide.tween_interval(0.1 + ARC_SECONDS if not flushed else 0.1)
		slide.tween_property(card, "position", _base(slot), SLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.finished.connect(func() -> void:
		_animating = false
		_place_cards())


## A second turn that starts before the first belt animation ends must not meet its slides or hops.
func _stop_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for tween in _side_tweens:
		if tween.is_valid():
			tween.kill()
	_side_tweens.clear()
	_animating = false
	_place_cards()


func _bounce_all() -> void:
	for index in _count:
		var card := cards.get_child(index) as Cartridge
		var rest := _base(index + 1) + Vector2(0, -LIFT_SELECTED if card.is_selected() else 0.0)
		var hop := create_tween()
		_side_tweens.append(hop)
		hop.tween_property(card, "position:y", rest.y - 4.0, 0.06).set_ease(Tween.EASE_OUT)
		hop.tween_property(card, "position:y", rest.y, 0.1).set_ease(Tween.EASE_IN)


func _base(slot: int) -> Vector2:
	var span := _count * CARD_SIZE + (_count - 1) * CARD_GAP
	return Vector2((size.x - span) * 0.5 + (slot - 1) * (CARD_SIZE + CARD_GAP), CARD_TOP)


func _place_cards() -> void:
	if _animating:
		return
	for index in cards.get_child_count():
		var card := cards.get_child(index) as Cartridge
		if index >= _count:
			continue
		card.scale = Vector2.ONE
		card.position = _base(index + 1) + Vector2(0, -LIFT_SELECTED if card.is_selected() else 0.0)
	for hatch: TextureButton in hatches.get_children():
		var slot := int(String(hatch.name).substr(5))
		hatch.position.x = _base(slot).x + (CARD_SIZE - 32.0) * 0.5


func _on_card_hover(cartridge: Cartridge) -> void:
	if cartridge.view == null:
		return
	tip_shown.emit(cartridge.view.title, cartridge.view.body, Rect2(cartridge.global_position, cartridge.size))


func _on_hatch_hover(slot: int) -> void:
	var hatch := hatches.get_node("Hatch%d" % slot) as Control
	tip_shown.emit("Hatch", FlushLabels.hint(slot).capitalize(), Rect2(hatch.global_position, hatch.size))
