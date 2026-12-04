class_name SideMeters
extends Control

## Quiet Downwell-style edge chrome for Tutorial Lesson 1: an oxygen tube and a depth
## track on the left, the quota gem-bar, pack and tool chips on the right. Icons and
## meters carry the meaning; the only text is a figure or two. The two columns share the
## width left of and right of the central gap, so nothing drifts or overlaps the shaft
## across 1152x648, 1280x720, and 1920x1080.

signal loot_tapped(index: int)
signal power_cell_tapped(spend: int)
signal tool_tapped(index: int)

@onready var _left_column: VBoxContainer = $Margin/Row/LeftColumn
@onready var _right_column: VBoxContainer = $Margin/Row/RightColumn
@onready var _o2_gauge: O2Gauge = $Margin/Row/LeftColumn/MeterRow/O2Gauge
@onready var _depth_track: DepthTrack = $Margin/Row/LeftColumn/MeterRow/DepthTrack
@onready var _quota_gauge: QuotaGauge = $Margin/Row/RightColumn/QuotaGauge
@onready var _pack_panel: PanelContainer = $Margin/Row/RightColumn/PackPanel
@onready var _pack_box: HBoxContainer = $Margin/Row/RightColumn/PackPanel/PackRow/PackSlots
@onready var _tools_panel: PanelContainer = $Margin/Row/RightColumn/ToolsPanel
@onready var _bat_row: HBoxContainer = $Margin/Row/RightColumn/ToolsPanel/ToolsBox/BatButtons
@onready var _tool_row: HBoxContainer = $Margin/Row/RightColumn/ToolsPanel/ToolsBox/ToolButtons

var _session: GameSession
var _pack_buttons: Array[ChromeButton] = []
var _bat_buttons: Array[ChromeButton] = []
var _tool_buttons: Array[ChromeButton] = []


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


## The little "O2 +2", "O2 -1" notes beside the tube, and the tube's own refill
## animation, for the turn that just resolved. `o2_before` is the air before the action.
func show_turn(report: TurnReport, o2_before: int, relics_before: int) -> void:
	if report == null or not report.legal or not is_node_ready():
		return
	if report.o2_restored > 0 and report.outcome != TurnResolver.OUTCOME_EXTRACTED:
		_o2_gauge.play_turn(o2_before, report.o2 + report.o2_drain)
	var delay := 0.0
	for floater in TurnFloaters.for_turn(report, o2_before, relics_before):
		if floater.anchor == TurnFloaters.AIR:
			_float_air(floater, delay)
			delay += 0.4


func _float_air(floater: TurnFloaters.Floater, delay: float) -> void:
	var note := Label.new()
	note.text = floater.text
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_font_override("font", UiKit.number_font())
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiKit.GOOD if floater.tone == PreviewSummary.GOOD else UiKit.BAD)
	note.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 1.0))
	note.add_theme_constant_override("outline_size", 6)
	note.modulate.a = 0.0
	add_child(note)
	var rect := _o2_gauge.get_global_rect()
	var clear_of_tracks := maxf(rect.end.x, _depth_track.get_global_rect().end.x) + 8.0
	var start := Vector2(clear_of_tracks, rect.position.y + rect.size.y * 0.45) - get_global_position()
	note.position = start
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(note, "modulate:a", 1.0, 0.05)
	tween.set_parallel(true)
	tween.tween_property(note, "position:y", start.y - 36.0, 1.0)
	tween.tween_property(note, "modulate:a", 0.0, 0.4).set_delay(0.7)
	tween.chain().tween_callback(note.queue_free)


func get_o2_global_rect() -> Rect2:
	return _o2_gauge.get_global_rect() if _o2_gauge != null else Rect2()


func get_tool_tray_global_rect() -> Rect2:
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
	_tools_panel.visible = hud.show_power_cells or hud.show_tools
	if not _tools_panel.visible:
		return
	var planner := _session.planner
	_bat_row.visible = hud.show_power_cells
	for i in _bat_buttons.size():
		var spend := i + 1
		var btn := _bat_buttons[i]
		btn.disabled = spend > hud.power_cells
		btn.set_look(ChromeButton.Kind.BOLT, UiKit.GOLD, "%d" % spend, planner.power_cells == spend)
	var hand := _session.run.state.hand.tools
	_tool_row.visible = hud.show_tools and not hand.is_empty()
	for i in _tool_buttons.size():
		var btn := _tool_buttons[i]
		if i < hand.size():
			var id := hand[i]
			btn.disabled = false
			btn.tooltip_text = DisplayNames.tool(id)
			btn.set_look(ChromeButton.Kind.GADGET, UiKit.GOOD, DisplayNames.tool_initials(id), planner.tool_id == id)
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
		_tool_buttons.append(_add_chip(_tool_row, Vector2(44, 30), func() -> void: tool_tapped.emit(idx)))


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
