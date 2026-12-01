class_name ConveyorStrip
extends Control

## Bottom-centered action conveyor for Tutorial Lesson 1.
## Renders the 3-card Dive 1 belt and expands to the full 5-card belt on Dive 2+,
## sized cleanly for 560x162 inside a Container parent.

signal card_tapped(slot: int)
signal flush_tapped(slot: int)
signal confirm_tapped
signal cancel_tapped
signal mode_tapped

@onready var _strip_panel: PanelContainer = $StripPanel
@onready var _chips_label: Label = $StripPanel/VBox/ActionBar/ChipsLabel
@onready var _mode_btn: Button = $StripPanel/VBox/ActionBar/ModeButton
@onready var _confirm_btn: Button = $StripPanel/VBox/ActionBar/ConfirmButton
@onready var _cancel_btn: Button = $StripPanel/VBox/ActionBar/CancelButton
@onready var _cards_row: HBoxContainer = $StripPanel/VBox/CardsRow

var _session: GameSession
var _slot_buttons: Dictionary = {}


func _ready() -> void:
	_style_container()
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


func get_slot_global_rect(slot: int) -> Rect2:
	if _slot_buttons.has(slot):
		var btn: Control = _slot_buttons[slot]
		return btn.get_global_rect()
	return _strip_panel.get_global_rect() if _strip_panel != null else get_global_rect()


func _update_action_bar() -> void:
	var planner := _session.planner
	var report := planner.preview()
	if report != null:
		var chips := PreviewSummary.chips(_session.resolver(), report, planner.previewed_action())
		var parts: PackedStringArray = []
		for chip in chips:
			parts.append("[%s]" % chip.text)
		_chips_label.text = "  ".join(parts)
		_chips_label.add_theme_color_override("font_color", UiKit.INK)
	else:
		_chips_label.text = HintText.for_session(_session).to_upper()
		_chips_label.add_theme_color_override("font_color", UiKit.DIM)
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
		var card_id := slots[slot - 1]
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(100, 114)
		col.add_theme_constant_override("separation", 3)
		if can_flush and conveyor.can_flush(slot):
			col.add_child(_make_flush_button(slot, conveyor, planner))
		else:
			var spacer := Control.new()
			spacer.custom_minimum_size = Vector2(0, 20)
			col.add_child(spacer)
		var card_btn := _make_card_button(slot, card_id, growth.get(slot, 0))
		col.add_child(card_btn)
		_cards_row.add_child(col)
		_slot_buttons[slot] = card_btn


func _make_flush_button(slot: int, conveyor: ConveyorState, planner: TurnPlanner) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(100, 20)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = FlushLabels.for_slot(slot)
	btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	btn.add_theme_font_size_override("font_size", 10)
	var active := planner.flushing and planner.slot == slot
	var battery := ConveyorState.earns_battery(slot)
	var bg := UiKit.BRASS if (battery and active) else (UiKit.BRASS_DARK if battery else (UiKit.ACTIVE_FILL if active else Color("#18364A")))
	var border := UiKit.GOLD if battery else UiKit.GOOD
	var ink := UiKit.PARCHMENT_INK if (battery and active) else (UiKit.GOLD if battery else UiKit.INK)
	_style_button(btn, bg, border, ink, 1)
	if FlushLabels.battery_wasted(slot, conveyor):
		btn.tooltip_text = "Battery full"
	var target_slot := slot
	btn.pressed.connect(func() -> void: flush_tapped.emit(target_slot))
	return btn


func _make_card_button(slot: int, card_id: String, grows_to: int) -> Button:
	var planner := _session.planner
	var selected := planner.slot == slot and not planner.flushing
	var strength := slot + (planner.batteries if selected else 0)
	var level := _session.run.state.level_of(card_id)
	var permitted := _session.tutorial.permits_slot(slot)
	var accent: Color = UiKit.CARD_COLOURS.get(card_id, UiKit.BRASS)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(100, 90)
	btn.focus_mode = Control.FOCUS_NONE
	var title := DisplayNames.card_label(card_id)
	if level >= RunState.LEVEL_II:
		title += " II"
	var shift_line := "\n[%d>%d]" % [slot, grows_to] if grows_to > 0 else ""
	btn.text = "%s\n\n%d%s" % [title, strength, shift_line]
	btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	btn.add_theme_font_size_override("font_size", 12)
	var bg := accent.darkened(0.30 if selected else 0.52)
	var border := UiKit.GOLD if (selected or level >= RunState.LEVEL_II) else accent.lightened(0.15)
	var ink := Color.WHITE if selected else UiKit.INK
	if not permitted:
		bg = bg.darkened(0.45)
		border = Color("#2C3B4B")
		ink = UiKit.DIM
	_style_button(btn, bg, border, ink, 3 if selected else 1)
	var target_slot := slot
	btn.pressed.connect(func() -> void: card_tapped.emit(target_slot))
	return btn


func _style_container() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.08, 0.13, 0.94)
	box.border_color = UiKit.BRASS_DARK
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(8)
	_strip_panel.add_theme_stylebox_override("panel", box)
	_chips_label.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	_style_button(_confirm_btn, UiKit.GOOD.darkened(0.25), UiKit.GOOD, UiKit.PARCHMENT_INK, 1)
	_style_button(_cancel_btn, Color("#7A231B"), UiKit.BAD, UiKit.INK, 1)
	_style_button(_mode_btn, UiKit.BRASS_DARK, UiKit.GOLD, UiKit.INK, 1)
	for btn in [_confirm_btn, _cancel_btn, _mode_btn]:
		btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))


func _style_button(btn: Button, bg: Color, border: Color, ink: Color, border_w: int) -> void:
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg.lightened(0.10) if state_name == "hover" else (bg.darkened(0.08) if state_name == "pressed" else bg)
		box.border_color = border
		box.set_border_width_all(border_w)
		box.set_corner_radius_all(3)
		btn.add_theme_stylebox_override(state_name, box)
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
