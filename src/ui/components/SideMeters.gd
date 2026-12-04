class_name SideMeters
extends Control

## The Dive HUD as objects on the walls (ART_BIBLE 10): the O2 pipe and the depth marks on the left,
## the ledger plaque, the satchel, the Power Cell rack and the tool hand on the right. Icons and
## meters carry the meaning; every object has a tooltip instead of a text gutter. The two columns
## share the width left and right of the central gap, so nothing overlaps the shaft at 1280x720.

signal loot_tapped(index: int)
signal power_cell_tapped(spend: int)
signal tool_tapped(index: int)
signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden
signal legend_tapped

## Width kept free for the play column between the two HUD columns (the lesson shell has a narrower one).
@export var center_gap: float = 660.0

const FLOATER := preload("res://src/ui/components/HudFloater.tscn")

const BACKPACK_BASE_WIDTH := 212.0
const BACKPACK_SLOT_WIDTH := 52.0

@onready var _left_column: VBoxContainer = %Left
@onready var _right_column: VBoxContainer = %Right
@onready var _o2_gauge: O2Gauge = %O2Gauge
@onready var _depth_track: DepthTrack = %DepthTrack
@onready var _stratum_label: Label = %StratumLabel
@onready var _ledger: LedgerGauge = %LedgerGauge
@onready var _pack_slots: HBoxContainer = %Slots
@onready var _backpack: Panel = %Backpack
@onready var _center_gap: Control = %CenterGap
@onready var _legend_button: Button = %LegendButton
@onready var _rack: PowerCellRack = %PowerCellRack
@onready var _tool_hand: Panel = %ToolHand
@onready var _tool_slots: HBoxContainer = %Tools

var _session: GameSession


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_gap.custom_minimum_size.x = center_gap
	_legend_button.pressed.connect(func() -> void: legend_tapped.emit())
	for hud_object in [_o2_gauge, _depth_track, _ledger, _rack]:
		hud_object.tip_shown.connect(func(title: String, body: String, anchor: Rect2) -> void: tip_shown.emit(title, body, anchor))
		hud_object.tip_hidden.connect(func() -> void: tip_hidden.emit())
	_rack.cell_pressed.connect(func(spend: int) -> void: power_cell_tapped.emit(spend))
	for index in _pack_slots.get_child_count():
		var slot := _pack_slots.get_child(index) as BackpackSlot
		slot.pressed.connect(func() -> void: loot_tapped.emit(index))
		slot.tip_shown.connect(func(title: String, body: String, anchor: Rect2) -> void: tip_shown.emit(title, body, anchor))
		slot.tip_hidden.connect(func() -> void: tip_hidden.emit())
	for index in _tool_slots.get_child_count():
		var slot := _tool_slots.get_child(index) as ToolSlot
		slot.pressed.connect(func() -> void: tool_tapped.emit(index))
		slot.tip_shown.connect(func(title: String, body: String, anchor: Rect2) -> void: tip_shown.emit(title, body, anchor))
		slot.tip_hidden.connect(func() -> void: tip_hidden.emit())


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
	_ledger.set_model(LedgerModel.for_dive(_session))
	_stratum_label.text = ("%s\n%s" % [hud.stratum_name.to_upper(), hud.dive_label()]) if hud.stratum_name != "" else hud.dive_label()
	_update_backpack(hud)
	_update_tools(hud)


## The little "O2 +2", "O2 -1" notes beside the pipe, and the pipe's own refill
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
	var note := FLOATER.instantiate() as HudFloater
	add_child(note)
	var rect := _o2_gauge.get_global_rect()
	var clear_of_tracks := maxf(rect.end.x, _depth_track.get_global_rect().end.x) + 8.0
	# The note floats beside the gauge in screen space, so its place is computed from the gauge rect.
	note.position = Vector2(clear_of_tracks, rect.position.y + rect.size.y * 0.45) - get_global_position()
	note.play(floater.text, Palette.token("GOOD") if floater.tone == PreviewSummary.GOOD else Palette.token("WARN"), delay)


func get_rack_global_center() -> Vector2:
	return _rack.get_global_rect().get_center() if _rack != null else Vector2.ZERO


func get_o2_global_rect() -> Rect2:
	return _o2_gauge.get_global_rect() if _o2_gauge != null else Rect2()


func get_tool_tray_global_rect() -> Rect2:
	return _tool_hand.get_global_rect() if _tool_hand != null else Rect2()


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
	var capacity := _session.resolver().backpack_capacity()
	_backpack.custom_minimum_size.x = BACKPACK_BASE_WIDTH + BACKPACK_SLOT_WIDTH * maxi(capacity - 3, 0)
	for index in _pack_slots.get_child_count():
		var slot := _pack_slots.get_child(index) as BackpackSlot
		slot.visible = index < capacity
		if index < hud.bubbles.size():
			slot.set_bubble(hud.bubbles[index])
		else:
			slot.clear()


func _update_tools(hud: HudModel) -> void:
	var planner := _session.planner
	_rack.visible = hud.show_power_cells
	_rack.set_state(hud.power_cells, planner.power_cells)
	var hand := _session.run.state.hand.tools
	_tool_hand.visible = hud.show_tools and not hand.is_empty()
	for index in _tool_slots.get_child_count():
		var slot := _tool_slots.get_child(index) as ToolSlot
		if index < hand.size():
			slot.set_tool(hand[index], planner.tool_id == hand[index])
		else:
			slot.clear()
