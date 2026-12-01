class_name SideMeters
extends Control

## Flanking Downwell-style side chrome for Tutorial Lesson 1 built with centered
## HBoxContainer framing around the central PlayColumn gap so nothing drifts or
## overlaps across 1152x648, 1280x720, and 1920x1080.

signal loot_tapped(index: int)
signal battery_tapped(spend: int)
signal gadget_tapped(index: int)

@onready var _left_column: VBoxContainer = $Margin/Row/LeftColumn
@onready var _right_column: VBoxContainer = $Margin/Row/RightColumn
@onready var _o2_panel: PanelContainer = $Margin/Row/LeftColumn/O2Panel
@onready var _o2_value: Label = $Margin/Row/LeftColumn/O2Panel/VBox/O2Value
@onready var _o2_bar: ProgressBar = $Margin/Row/LeftColumn/O2Panel/VBox/O2Bar
@onready var _drain_label: Label = $Margin/Row/LeftColumn/O2Panel/VBox/DrainLabel
@onready var _warning_label: Label = $Margin/Row/LeftColumn/O2Panel/VBox/WarningLabel
@onready var _depth_panel: PanelContainer = $Margin/Row/LeftColumn/DepthPanel
@onready var _depth_value: Label = $Margin/Row/LeftColumn/DepthPanel/VBox/DepthValue

@onready var _quota_panel: PanelContainer = $Margin/Row/RightColumn/QuotaPanel
@onready var _quota_value: Label = $Margin/Row/RightColumn/QuotaPanel/VBox/QuotaValue
@onready var _quota_bar: ProgressBar = $Margin/Row/RightColumn/QuotaPanel/VBox/QuotaBar
@onready var _dive_value: Label = $Margin/Row/RightColumn/QuotaPanel/VBox/DiveValue
@onready var _pack_panel: PanelContainer = $Margin/Row/RightColumn/PackPanel
@onready var _pack_box: HBoxContainer = $Margin/Row/RightColumn/PackPanel/VBox/PackSlots
@onready var _tools_panel: PanelContainer = $Margin/Row/RightColumn/ToolsPanel
@onready var _bat_label: Label = $Margin/Row/RightColumn/ToolsPanel/VBox/BatLabel
@onready var _bat_row: HBoxContainer = $Margin/Row/RightColumn/ToolsPanel/VBox/BatButtons
@onready var _gadget_row: HBoxContainer = $Margin/Row/RightColumn/ToolsPanel/VBox/GadgetButtons

var _session: GameSession
var _pack_buttons: Array[Button] = []
var _bat_buttons: Array[Button] = []
var _gadget_buttons: Array[Button] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_panel_themes()
	_build_slot_buttons()


func bind(session: GameSession) -> void:
	_session = session
	refresh()


func refresh() -> void:
	if _session == null or not is_node_ready():
		return
	var hud := HudModel.from(_session)
	var preview := _representative_preview()
	var bar := O2BarModel.from(hud.o2, hud.max_o2, preview) if preview != null else O2BarModel.from(hud.o2, hud.max_o2, TurnReport.illegal("", null))
	_update_o2(hud, bar)
	_depth_value.text = "%d / %d" % [hud.depth, _session.run.trench.length()]
	_update_quota(hud)
	_update_backpack(hud)
	_update_tools(hud)


func get_o2_global_rect() -> Rect2:
	return _o2_panel.get_global_rect() if _o2_panel != null else Rect2()


func get_gadget_tray_global_rect() -> Rect2:
	return _tools_panel.get_global_rect() if _tools_panel != null else Rect2()


func get_left_column_global_rect() -> Rect2:
	return _left_column.get_global_rect() if _left_column != null else Rect2()


func get_right_column_global_rect() -> Rect2:
	return _right_column.get_global_rect() if _right_column != null else Rect2()


func _representative_preview() -> TurnReport:
	var planner := _session.planner
	if not planner.has_selection():
		return null
	if not planner.is_targeted():
		return planner.preview()
	return planner.focus.report if planner.focus != null else null


func _update_o2(hud: HudModel, bar: O2BarModel) -> void:
	if bar.current != bar.after:
		_o2_value.text = "%d>%d / %d" % [bar.current, bar.after, hud.max_o2]
	else:
		_o2_value.text = "%d / %d" % [hud.o2, hud.max_o2]
	_o2_bar.max_value = maxi(hud.max_o2, 1)
	_o2_bar.value = hud.o2
	var colour := UiKit.GOOD
	if hud.oxygen_level == OxygenAlert.CRITICAL or bar.fatal:
		colour = UiKit.BAD
	elif hud.oxygen_level == OxygenAlert.LOW or hud.warning != TurnaroundWarning.NONE:
		colour = UiKit.WARN
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	fill.set_corner_radius_all(2)
	_o2_bar.add_theme_stylebox_override("fill", fill)
	_drain_label.text = "-%d O2 / TURN" % hud.drain
	_drain_label.add_theme_color_override("font_color", UiKit.WARN if hud.backpack_used > 0 else UiKit.DIM)
	if hud.warning != TurnaroundWarning.NONE:
		_warning_label.visible = true
		_warning_label.text = TurnaroundWarning.text(hud.warning)
		_warning_label.add_theme_color_override("font_color", UiKit.BAD if hud.warning == TurnaroundWarning.BLACKOUT_RISK else UiKit.WARN)
	else:
		_warning_label.visible = false


func _update_quota(hud: HudModel) -> void:
	var ledger := LedgerModel.for_dive(_session)
	_quota_value.text = "%s RP" % ledger.label
	_quota_bar.max_value = maxi(hud.quota, 1)
	_quota_bar.value = mini(hud.research_points, hud.quota)
	_dive_value.text = "DIVE %d / %d" % [hud.dive, hud.dives]


func _update_backpack(hud: HudModel) -> void:
	for i in _pack_buttons.size():
		var btn := _pack_buttons[i]
		if i < hud.bubbles.size():
			var b := hud.bubbles[i]
			btn.text = "x%d" % b.count if b.is_stack else "%d*" % b.dots
			var col: Color = UiKit.DOT_COLOURS.get(b.dots, UiKit.GOLD)
			_style_small_button(btn, Color("#1D2E3F"), col, UiKit.INK)
			btn.disabled = false
		else:
			btn.text = "-"
			_style_small_button(btn, Color("#0E1824"), Color("#28394C"), UiKit.DIM)
			btn.disabled = true


func _update_tools(hud: HudModel) -> void:
	_tools_panel.visible = hud.show_batteries or hud.show_gadgets
	if not _tools_panel.visible:
		return
	var planner := _session.planner
	_bat_label.visible = hud.show_batteries
	_bat_row.visible = hud.show_batteries
	_bat_label.text = "BAT %d/%d" % [hud.batteries, hud.max_batteries]
	for i in _bat_buttons.size():
		var spend := i + 1
		var btn := _bat_buttons[i]
		var can := spend <= hud.batteries
		var active := planner.batteries == spend
		btn.disabled = not can
		_style_small_button(btn, UiKit.ACTIVE_FILL if active else Color("#192634"), UiKit.GOLD if active else (UiKit.BRASS if can else Color("#28394C")), UiKit.INK if can else UiKit.DIM)
	_gadget_row.visible = hud.show_gadgets
	var hand := _session.run.state.hand.gadgets
	for i in _gadget_buttons.size():
		var btn := _gadget_buttons[i]
		if i < hand.size():
			var id := hand[i]
			var armed := planner.gadget_id == id
			btn.text = DisplayNames.gadget_initials(id)
			btn.disabled = false
			_style_small_button(btn, UiKit.ACTIVE_FILL if armed else Color("#203042"), UiKit.GOLD if armed else UiKit.GOOD, UiKit.INK)
		else:
			btn.text = "-"
			btn.disabled = true
			_style_small_button(btn, Color("#0E1824"), Color("#28394C"), UiKit.DIM)


func _build_slot_buttons() -> void:
	for i in UiMetrics.BACKPACK_BUBBLES:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(46, 32)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", UiKit.number_font())
		btn.add_theme_font_size_override("font_size", 14)
		var idx := i
		btn.pressed.connect(func() -> void: loot_tapped.emit(idx))
		_pack_box.add_child(btn)
		_pack_buttons.append(btn)
	for spend in range(1, UiMetrics.MAX_BATTERY_BUTTONS + 1):
		var btn := Button.new()
		btn.text = "+%d" % spend
		btn.custom_minimum_size = Vector2(46, 26)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", UiKit.number_font())
		btn.add_theme_font_size_override("font_size", 13)
		var s := spend
		btn.pressed.connect(func() -> void: battery_tapped.emit(s))
		_bat_row.add_child(btn)
		_bat_buttons.append(btn)
	for i in UiMetrics.MAX_GADGET_BUTTONS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(46, 28)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
		btn.add_theme_font_size_override("font_size", 11)
		var idx := i
		btn.pressed.connect(func() -> void: gadget_tapped.emit(idx))
		_gadget_row.add_child(btn)
		_gadget_buttons.append(btn)


func _apply_panel_themes() -> void:
	var panel_box := StyleBoxFlat.new()
	panel_box.bg_color = Color(0.05, 0.09, 0.14, 0.90)
	panel_box.border_color = UiKit.BRASS_DARK
	panel_box.set_border_width_all(1)
	panel_box.set_corner_radius_all(4)
	panel_box.set_content_margin_all(10)
	for panel in [_o2_panel, _depth_panel, _quota_panel, _pack_panel, _tools_panel]:
		panel.add_theme_stylebox_override("panel", panel_box)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#08121C")
	bar_bg.border_color = UiKit.BRASS_DARK
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(2)
	_o2_bar.add_theme_stylebox_override("background", bar_bg)
	_quota_bar.add_theme_stylebox_override("background", bar_bg)
	var gold_fill := StyleBoxFlat.new()
	gold_fill.bg_color = UiKit.GOLD
	gold_fill.set_corner_radius_all(2)
	_quota_bar.add_theme_stylebox_override("fill", gold_fill)
	for lbl in [_o2_value, _depth_value, _quota_value]:
		lbl.add_theme_font_override("font", UiKit.number_font())
	for lbl in [
		$Margin/Row/LeftColumn/O2Panel/VBox/O2Title,
		_drain_label,
		_warning_label,
		$Margin/Row/LeftColumn/DepthPanel/VBox/DepthTitle,
		$Margin/Row/RightColumn/QuotaPanel/VBox/QuotaTitle,
		_dive_value,
		$Margin/Row/RightColumn/PackPanel/VBox/PackTitle,
		_bat_label,
	]:
		lbl.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))


func _style_small_button(btn: Button, bg: Color, border: Color, ink: Color) -> void:
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg.lightened(0.08) if state_name == "hover" else bg
		box.border_color = border
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		btn.add_theme_stylebox_override(state_name, box)
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_disabled_color", UiKit.DIM)
