class_name PlayColumn
extends Control

## Centered vertical play column for Tutorial Lesson 1. Uses a real VBoxContainer
## so Row 0 (Submarine) and all trench tiles scale cleanly across 1152x648,
## 1280x720, and 1920x1080 without overlap or clipping.

signal row_tapped(row: int, column: int)

const TEX_DIVER_IDLE := preload("res://assets/sprites/diving/PNG/player/player-idle.png")
const TEX_DIVER_SWIM := preload("res://assets/sprites/diving/PNG/player/player-swiming.png")

const DIVER_IDLE_FRAMES := 6
const DIVER_SWIM_FRAMES := 7
const DIVER_FRAME_SIZE := Vector2(80, 80)

@onready var _shaft_panel: PanelContainer = $ShaftPanel
@onready var _diver_lane: Control = $ShaftPanel/InnerMargin/BodyHBox/DiverLane
@onready var _diver_sprite: TextureRect = $ShaftPanel/InnerMargin/BodyHBox/DiverLane/DiverSprite
@onready var _rows_vbox: VBoxContainer = $ShaftPanel/InnerMargin/BodyHBox/RowsHost/RowsVBox
@onready var _collapse_layer: Control = $ShaftPanel/InnerMargin/BodyHBox/RowsHost/CollapseLayer

var _session: GameSession
var _destinations: Array[TurnPlanner.Destination] = []
var _row_buttons: Dictionary = {}
var _collapse_nodes: Array[Control] = []
var _collapse_plan: CollapsePlan = null
var _collapse_time: float = 0.0
var _animated_plan: CollapsePlan = null

var _diver_row: float = 0.0
var _diver_tween: Tween = null
var _diver_atlas: AtlasTexture = null
var _anim_time: float = 0.0
var _swimming: bool = false


func _ready() -> void:
	_style_shaft()
	_diver_atlas = AtlasTexture.new()
	_diver_atlas.atlas = TEX_DIVER_IDLE
	_diver_atlas.region = Rect2(Vector2.ZERO, DIVER_FRAME_SIZE)
	_diver_sprite.texture = _diver_atlas
	_rows_vbox.sort_children.connect(func() -> void: _place_diver(_diver_row))
	resized.connect(func() -> void:
		_place_diver(_diver_row)
		if _collapse_plan != null:
			_update_collapse_overlay())


func bind(session: GameSession) -> void:
	_session = session
	_diver_row = float(_current_row())
	_collapse_plan = null
	_animated_plan = null
	refresh()


func refresh() -> void:
	if _session == null or not is_node_ready():
		return
	_destinations = _session.planner.destinations()
	_rebuild_rows()
	_place_diver.call_deferred(_diver_row)


func animate_diver_to_current() -> void:
	if _session == null or not is_node_ready():
		return
	var target := float(_current_row())
	if is_equal_approx(target, _diver_row):
		_place_diver(target)
		return
	if _diver_tween != null and _diver_tween.is_running():
		_diver_tween.kill()
	_swimming = true
	var rows := absf(target - _diver_row)
	_diver_tween = create_tween()
	_diver_tween.tween_method(_place_diver, _diver_row, target, maxf(0.14, rows * 0.10)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_diver_tween.finished.connect(func() -> void: _swimming = false)


func snap_diver_to_current() -> void:
	if _session == null or not is_node_ready():
		return
	if _diver_tween != null and _diver_tween.is_running():
		_diver_tween.kill()
	_swimming = false
	_diver_row = float(_current_row())
	_place_diver.call_deferred(_diver_row)


func begin_collapse(plan: CollapsePlan) -> void:
	if plan == null or plan == _animated_plan:
		return
	_animated_plan = plan
	_collapse_plan = plan
	_collapse_time = 0.0
	_rebuild_collapse_overlay()


func is_collapsing() -> bool:
	return _collapse_plan != null


func get_row_global_rect(row: int) -> Rect2:
	if _row_buttons.has(row):
		var btn: Control = _row_buttons[row]
		return btn.get_global_rect()
	return get_column_global_rect()


func get_column_global_rect() -> Rect2:
	return _shaft_panel.get_global_rect() if _shaft_panel != null else get_global_rect()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	_tick_diver_sprite()
	if _collapse_plan != null and _session != null and not _session.run.state.hand.has_pending_offer():
		_collapse_time += delta
		_update_collapse_overlay()
		if CollapseAnimation.is_finished(_collapse_time):
			_collapse_plan = null
			_clear_collapse_overlay()
			refresh()


func _tick_diver_sprite() -> void:
	if _diver_atlas == null:
		return
	var tex := TEX_DIVER_SWIM if _swimming else TEX_DIVER_IDLE
	var count := DIVER_SWIM_FRAMES if _swimming else DIVER_IDLE_FRAMES
	var fps := 10.0 if _swimming else 6.0
	if _diver_atlas.atlas != tex:
		_diver_atlas.atlas = tex
	var frame := int(floor(_anim_time * fps)) % count
	_diver_atlas.region = Rect2(frame * DIVER_FRAME_SIZE.x, 0.0, DIVER_FRAME_SIZE.x, DIVER_FRAME_SIZE.y)


func _current_row() -> int:
	return _session.run.trench.row_of(_session.resolver().depth)


func _row_center_y(row: float) -> float:
	var row_count := maxi(_row_buttons.size(), 1)
	var lo := clampi(floori(row), 0, row_count - 1)
	var hi := clampi(ceili(row), 0, row_count - 1)
	if _row_buttons.has(lo) and _row_buttons.has(hi):
		var a: Control = _row_buttons[lo]
		var b: Control = _row_buttons[hi]
		if a.size.y > 0.0 and b.size.y > 0.0:
			var t := row - float(lo)
			return lerpf(a.position.y + a.size.y * 0.5, b.position.y + b.size.y * 0.5, t)
	var h := maxf(_diver_lane.size.y, 360.0)
	var slot_h := h / float(row_count)
	return (row + 0.5) * slot_h


func _place_diver(row: float) -> void:
	_diver_row = row
	var sprite_h := _diver_sprite.size.y if _diver_sprite.size.y > 0.0 else 44.0
	var sprite_w := _diver_sprite.size.x if _diver_sprite.size.x > 0.0 else 44.0
	var x := maxf((_diver_lane.size.x - sprite_w) * 0.5, 2.0)
	var y := _row_center_y(row) - sprite_h * 0.5
	_diver_sprite.position = Vector2(x, y)


func _style_shaft() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.07, 0.12, 0.92)
	box.border_color = UiKit.BRASS_DARK
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	_shaft_panel.add_theme_stylebox_override("panel", box)


func _rebuild_rows() -> void:
	for child in _rows_vbox.get_children():
		_rows_vbox.remove_child(child)
		child.queue_free()
	_row_buttons.clear()
	var dest_by_row := {}
	for d in _destinations:
		dest_by_row[d.row] = d
	var sub_btn := _make_submarine_button(dest_by_row.get(0, null))
	_rows_vbox.add_child(sub_btn)
	_row_buttons[0] = sub_btn
	var cells := TrenchLayout.cells(_session.resolver())
	for cell in cells:
		if cell.row <= 0:
			continue
		var btn := _make_tile_button(cell, dest_by_row.get(cell.row, null))
		btn.modulate.a = 0.0 if _collapse_plan != null else 1.0
		_rows_vbox.add_child(btn)
		_row_buttons[cell.row] = btn


func _make_submarine_button(dest: TurnPlanner.Destination) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	var hud := HudModel.from(_session)
	var warn := TurnaroundWarning.pulses_submarine(hud.warning)
	var focused := dest != null and _session.planner.is_focus(dest)
	var bg := Color("#3B2D10")
	var border := UiKit.GOLD if (warn or focused) else UiKit.BRASS
	if dest != null:
		bg = bg.lightened(0.16)
		border = PreviewHighlights.fill(dest.highlight).lightened(0.2) if not focused else Color.WHITE
	_apply_tile_style(btn, bg, border, 3 if (focused or warn) else 2)
	btn.text = "SUBMARINE  [SURFACE]" if dest != null else "SUBMARINE"
	btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", UiKit.GOLD if not focused else Color.WHITE)
	btn.pressed.connect(func() -> void: row_tapped.emit(0, TrenchLayout.CENTRE))
	return btn


func _make_tile_button(cell: TrenchLayout.Cell, dest: TurnPlanner.Destination) -> Button:
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	var focused := dest != null and _session.planner.is_focus(dest)
	var bg := _cell_fill(cell)
	var border := _cell_border(cell)
	var border_w := 1
	if dest != null:
		var hl := PreviewHighlights.fill(dest.highlight)
		bg = bg.lerp(Color(hl.r, hl.g, hl.b, 1.0), 0.35 if focused else 0.22)
		border = Color.WHITE if focused else Color(hl.r, hl.g, hl.b, 1.0).lightened(0.2)
		border_w = 3 if focused else 2
	_apply_tile_style(btn, bg, border, border_w)
	btn.text = _cell_text(cell, dest, focused)
	btn.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", _cell_ink(cell, focused))
	var target_row := cell.row
	var target_col := cell.column
	btn.pressed.connect(func() -> void: row_tapped.emit(target_row, target_col))
	return btn


func _cell_fill(cell: TrenchLayout.Cell) -> Color:
	if cell.is_stack:
		return Color("#3B2E0E")
	if cell.has_coral:
		return Color("#52253A")
	if cell.has_vent:
		return Color("#3F231B")
	if cell.current_dir != 0:
		return Color("#16324A")
	if cell.dots > 0:
		return Color("#22324A")
	return Color("#192634")


func _cell_border(cell: TrenchLayout.Cell) -> Color:
	if cell.is_stack:
		return UiKit.GOLD
	if cell.dots > 0:
		return UiKit.DOT_COLOURS.get(cell.dots, UiKit.BRASS_DARK)
	return Color("#2C4054")


func _cell_ink(cell: TrenchLayout.Cell, focused: bool) -> Color:
	if focused:
		return Color.WHITE
	if cell.is_stack:
		return UiKit.GOLD
	if cell.dots > 0:
		return UiKit.DOT_COLOURS.get(cell.dots, UiKit.INK)
	return Color("#6E879E")


func _cell_text(cell: TrenchLayout.Cell, dest: TurnPlanner.Destination, focused: bool) -> String:
	var tag := ""
	if cell.is_stack:
		tag = "RUIN STACK x%d (%d PTS)" % [cell.stack_count, cell.points]
	elif cell.dots > 0:
		var dots_str := "*".repeat(cell.dots)
		if cell.points >= 0:
			tag = "%s  RELIC  %d PTS" % [dots_str, cell.points]
		else:
			tag = "%s  %d-DOT RELIC" % [dots_str, cell.dots]
	elif cell.has_coral:
		tag = "BRITTLE CORAL (+1 MOVE)"
	elif cell.has_vent:
		tag = "THERMAL VENT (+2 O2)"
	elif cell.current_dir != 0:
		tag = "CURRENT %s" % ("DOWN" if cell.current_dir == Direction.DOWN else "UP")
	else:
		tag = "SAND"
	if focused:
		return "[TAP AGAIN]  %s" % tag
	if dest != null:
		return "> %s" % tag
	return tag


func _apply_tile_style(btn: Button, bg: Color, border: Color, border_w: int) -> void:
	for state_name in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg.lightened(0.08) if state_name == "hover" else (bg.darkened(0.08) if state_name == "pressed" else bg)
		box.border_color = border
		box.set_border_width_all(border_w)
		box.set_corner_radius_all(3)
		btn.add_theme_stylebox_override(state_name, box)


func _rebuild_collapse_overlay() -> void:
	_clear_collapse_overlay()
	for row_key in _row_buttons:
		if row_key > 0:
			_row_buttons[row_key].modulate.a = 0.0
	_update_collapse_overlay()


func _update_collapse_overlay() -> void:
	if _collapse_plan == null:
		return
	var frames := CollapseAnimation.frames(_collapse_plan, CollapseAnimation.progress_at(_collapse_time))
	var host_size := _collapse_layer.size
	if host_size.x <= 0.0 or host_size.y <= 0.0:
		return
	var max_rows := maxi(_collapse_plan.entries.size() + 1, _row_buttons.size())
	var gap := 4.0
	var row_h := maxf((host_size.y - gap * float(max_rows - 1)) / float(max_rows), 24.0)
	var pitch := row_h + gap
	while _collapse_nodes.size() < frames.size():
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
		lbl.add_theme_font_size_override("font_size", 12)
		panel.add_child(lbl)
		_collapse_layer.add_child(panel)
		_collapse_nodes.append(panel)
	for i in _collapse_nodes.size():
		var panel: PanelContainer = _collapse_nodes[i]
		if i >= frames.size() or frames[i].alpha <= 0.01:
			panel.visible = false
			continue
		var frame := frames[i]
		panel.visible = true
		panel.position = Vector2(0.0, frame.row * pitch)
		panel.size = Vector2(host_size.x, row_h)
		panel.modulate = Color(1, 1, 1, frame.alpha)
		var cell := TrenchLayout.Cell.new(frame.tile, frame.from_depth)
		var box := StyleBoxFlat.new()
		box.bg_color = _cell_fill(cell)
		box.border_color = _cell_border(cell)
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		panel.add_theme_stylebox_override("panel", box)
		var lbl: Label = panel.get_child(0)
		lbl.text = _cell_text(cell, null, false)
		lbl.add_theme_color_override("font_color", _cell_ink(cell, false))


func _clear_collapse_overlay() -> void:
	for node in _collapse_nodes:
		_collapse_layer.remove_child(node)
		node.queue_free()
	_collapse_nodes.clear()
