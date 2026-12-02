class_name SideMeters
extends Control

## Quiet Downwell-style edge chrome for Tutorial Lesson 1: an oxygen tube and a depth
## track on the left, the quota gem-bar, pack and tool chips on the right. Icons and
## meters carry the meaning; the only text is a figure or two. The two columns share the
## width left of and right of the central gap, so nothing drifts or overlaps the shaft
## across 1152x648, 1280x720, and 1920x1080.

signal loot_tapped(index: int)
signal power_cell_tapped(spend: int)
signal gadget_tapped(index: int)

@onready var _left_column: VBoxContainer = $Margin/Row/LeftColumn
@onready var _right_column: VBoxContainer = $Margin/Row/RightColumn
@onready var _o2_gauge: O2Gauge = $Margin/Row/LeftColumn/MeterRow/O2Gauge
@onready var _depth_track: DepthTrack = $Margin/Row/LeftColumn/MeterRow/DepthTrack
@onready var _quota_gauge: QuotaGauge = $Margin/Row/RightColumn/QuotaGauge
@onready var _pack_panel: PanelContainer = $Margin/Row/RightColumn/PackPanel
@onready var _pack_box: HBoxContainer = $Margin/Row/RightColumn/PackPanel/PackRow/PackSlots
@onready var _tools_panel: PanelContainer = $Margin/Row/RightColumn/ToolsPanel
@onready var _bat_row: HBoxContainer = $Margin/Row/RightColumn/ToolsPanel/ToolsBox/BatButtons
@onready var _gadget_row: HBoxContainer = $Margin/Row/RightColumn/ToolsPanel/ToolsBox/GadgetButtons

var _session: GameSession
var _pack_buttons: Array[ChromeButton] = []
var _bat_buttons: Array[ChromeButton] = []
var _gadget_buttons: Array[ChromeButton] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for panel in [_pack_panel, _tools_panel]:
		panel.add_theme_stylebox_override("panel", _panel_box())
	_build_slot_buttons()


func bind(session: GameSession) -> void:
	_session = session
	refresh()


func refresh() -> void:
	if _session == null or not is_node_ready():
		return
	var hud := HudModel.from(_session)
	var preview := _representative_preview()
	var bar := O2BarModel.from(hud.o2, hud.max_o2, preview if preview != null else TurnReport.illegal("", null))
	_o2_gauge.set_state(hud, bar)
	_depth_track.set_state(hud.depth, _session.run.trench.length())
	_quota_gauge.set_state(LedgerModel.for_dive(_session))
	_update_backpack(hud)
	_update_tools(hud)


func get_o2_global_rect() -> Rect2:
	return _o2_gauge.get_global_rect() if _o2_gauge != null else Rect2()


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


func _update_backpack(hud: HudModel) -> void:
	for i in _pack_buttons.size():
		var btn := _pack_buttons[i]
		if i < hud.bubbles.size():
			var b := hud.bubbles[i]
			var col: Color = UiKit.DOT_COLOURS.get(b.dots, UiKit.GOLD)
			btn.set_look(ChromeButton.Kind.RELIC, col, "x%d" % b.count, false, b.dots, b.is_stack)
			btn.disabled = false
		else:
			btn.set_look(ChromeButton.Kind.EMPTY)
			btn.disabled = true


func _update_tools(hud: HudModel) -> void:
	_tools_panel.visible = hud.show_power_cells or hud.show_gadgets
	if not _tools_panel.visible:
		return
	var planner := _session.planner
	_bat_row.visible = hud.show_power_cells
	for i in _bat_buttons.size():
		var spend := i + 1
		var btn := _bat_buttons[i]
		btn.disabled = spend > hud.power_cells
		btn.set_look(ChromeButton.Kind.BOLT, UiKit.GOLD, "%d" % spend, planner.power_cells == spend)
	var hand := _session.run.state.hand.gadgets
	_gadget_row.visible = hud.show_gadgets and not hand.is_empty()
	for i in _gadget_buttons.size():
		var btn := _gadget_buttons[i]
		if i < hand.size():
			var id := hand[i]
			btn.disabled = false
			btn.tooltip_text = DisplayNames.gadget(id)
			btn.set_look(ChromeButton.Kind.GADGET, UiKit.GOOD, DisplayNames.gadget_initials(id), planner.gadget_id == id)
		else:
			btn.disabled = true
			btn.tooltip_text = ""
			btn.set_look(ChromeButton.Kind.EMPTY)


func _build_slot_buttons() -> void:
	for i in UiMetrics.BACKPACK_BUBBLES:
		var idx := i
		_pack_buttons.append(_add_chip(_pack_box, Vector2(44, 40), func() -> void: loot_tapped.emit(idx)))
	for spend in range(1, UiMetrics.MAX_POWER_CELL_BUTTONS + 1):
		var s := spend
		_bat_buttons.append(_add_chip(_bat_row, Vector2(44, 30), func() -> void: power_cell_tapped.emit(s)))
	for i in UiMetrics.MAX_GADGET_BUTTONS:
		var idx := i
		_gadget_buttons.append(_add_chip(_gadget_row, Vector2(44, 30), func() -> void: gadget_tapped.emit(idx)))


func _add_chip(parent: Control, min_size: Vector2, on_press: Callable) -> ChromeButton:
	var btn := ChromeButton.new()
	btn.custom_minimum_size = min_size
	btn.pressed.connect(on_press)
	parent.add_child(btn)
	return btn


func _panel_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ChromeStyle.PLATE
	box.border_color = ChromeStyle.EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(ChromeStyle.RADIUS)
	box.set_content_margin_all(6)
	return box
