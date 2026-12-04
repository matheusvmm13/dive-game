class_name ConveyorStrip
extends Control

## Bottom-centered convoy for Tutorial Lesson 1: action cards ride a drifting belt.
## Renders the 3-card Dive 1 belt and expands to the full 5-card belt on Dive 2+,
## sized cleanly for 560x162 inside a Container parent. Icon pods, a flush chip over
## slots 3-5, and a preview/confirm bar that only appears while a card is selected.

signal card_tapped(slot: int)
signal flush_tapped(slot: int)
signal confirm_tapped
signal cancel_tapped
signal mode_tapped

@onready var _deck: BeltDeck = $BeltDeck
@onready var _chips_label: Label = $VBox/ActionBar/ChipsLabel
@onready var _mode_btn: Button = $VBox/ActionBar/ModeButton
@onready var _confirm_btn: ChromeButton = $VBox/ActionBar/ConfirmButton
@onready var _cancel_btn: ChromeButton = $VBox/ActionBar/CancelButton
@onready var _cards_row: HBoxContainer = $VBox/CardsRow

var _session: GameSession
var _slot_buttons: Dictionary = {}


func _ready() -> void:
	_style_action_bar()
	_confirm_btn.pressed.connect(func() -> void: confirm_tapped.emit())
	_cancel_btn.pressed.connect(func() -> void: cancel_tapped.emit())
	_mode_btn.pressed.connect(func() -> void: mode_tapped.emit())


func bind(session: GameSession) -> void:
	_session = session
	refresh()


func refresh() -> void:
	if _session == null or not is_node_ready():
		return
	_update_action_bar()
	_rebuild_cards()


## Power printed on the card in `slot`: what it will do, after Power Cells and, for
## Propellers, after the carried weight.
func card_power(slot: int) -> int:
	return (_slot_buttons[slot] as ConvoyCard).power if _slot_buttons.has(slot) else 0


func get_slot_global_rect(slot: int) -> Rect2:
	if _slot_buttons.has(slot):
		var card: ConvoyCard = _slot_buttons[slot]
		return card.get_body_global_rect()
	return _deck.get_global_rect() if _deck != null else get_global_rect()


func _update_action_bar() -> void:
	var planner := _session.planner
	var report := planner.preview()
	var chips_text := ""
	if report != null:
		var parts: PackedStringArray = []
		for chip in PreviewSummary.chips(_session.resolver(), report, planner.previewed_action()):
			parts.append("[%s]" % chip.text)
		chips_text = "  ".join(parts)
	_chips_label.text = chips_text
	_chips_label.visible = chips_text != ""
	var mode_text := TapRouter.mode_label(_session)
	_mode_btn.visible = mode_text != ""
	_mode_btn.text = mode_text
	_confirm_btn.visible = planner.is_confirmable()
	_cancel_btn.visible = planner.has_selection()


func _rebuild_cards() -> void:
	for child in _cards_row.get_children():
		_cards_row.remove_child(child)
		child.queue_free()
	_slot_buttons.clear()
	var planner := _session.planner
	var conveyor := _session.resolver().conveyor
	var slots := planner.display_slots()
	var growth := {}
	for pair in planner.shift_preview():
		growth[pair.x] = pair.y
	var can_flush := _session.tutorial.permits_flush()
	for slot in range(1, slots.size() + 1):
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(100, 103)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 3)
		if can_flush and conveyor.can_flush(slot):
			col.add_child(_make_flush_button(slot, conveyor, planner))
		else:
			var spacer := Control.new()
			spacer.custom_minimum_size = Vector2(0, 20)
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(spacer)
		var card_btn := _make_card_button(slot, slots[slot - 1], growth.get(slot, 0))
		col.add_child(card_btn)
		_cards_row.add_child(col)
		_slot_buttons[slot] = card_btn


func _make_flush_button(slot: int, conveyor: ConveyorState, planner: TurnPlanner) -> ChromeButton:
	var btn := ChromeButton.new()
	btn.custom_minimum_size = Vector2(56, 20)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var power_cell := ConveyorState.earns_power_cell(slot)
	var active := planner.flushing and planner.slot == slot
	btn.set_look(ChromeButton.Kind.BOLT_FLUSH if power_cell else ChromeButton.Kind.CYCLE, UiKit.GOLD if power_cell else UiKit.GOOD, "", active)
	btn.tooltip_text = FlushLabels.hint(slot)
	btn.struck = FlushLabels.power_cell_wasted(slot, conveyor)
	var target_slot := slot
	btn.pressed.connect(func() -> void: flush_tapped.emit(target_slot))
	return btn


func _make_card_button(slot: int, card_id: String, grows_to: int) -> ConvoyCard:
	var planner := _session.planner
	var selected := planner.slot == slot and not planner.flushing
	var strength := slot + (planner.power_cells if selected else 0)
	var penalty := 0
	if card_id == ConveyorState.ID_PROPELLERS:
		penalty = strength - PropellersCard.budget(_session.resolver(), strength)
		strength -= penalty
	var btn := ConvoyCard.new()
	btn.custom_minimum_size = Vector2(100, 80)
	btn.set_card(card_id, slot, strength, grows_to, _session.run.state.level_of(card_id), selected, _session.tutorial.permits_slot(slot), penalty)
	var target_slot := slot
	btn.pressed.connect(func() -> void: card_tapped.emit(target_slot))
	return btn


func _style_action_bar() -> void:
	_chips_label.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	_mode_btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = ChromeStyle.PLATE_SOLID.lightened(0.1 if state_name == "hover" else 0.0)
		box.border_color = UiKit.GOLD
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		_mode_btn.add_theme_stylebox_override(state_name, box)
	_mode_btn.add_theme_color_override("font_color", UiKit.INK)
	_confirm_btn.set_look(ChromeButton.Kind.CHECK, UiKit.GOOD)
	_cancel_btn.set_look(ChromeButton.Kind.CROSS, UiKit.BAD)
