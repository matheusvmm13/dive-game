class_name PlayColumn
extends Control

## Centered swim column for Tutorial Lesson 1. A one-wide TileMapLayer (the shared
## trench TileSet) draws the trench as a path of square rounded tiles, one per row;
## the diver swims over it and lands on the chosen cell. Cell rects (coach spotlight,
## tap targets, diver) all derive from the map's cell geometry, so they stay aligned
## across 1152x648, 1280x720, and 1920x1080.

signal row_tapped(row: int, column: int)

const TEX_DIVER_IDLE := preload("res://assets/sprites/diving/PNG/player/player-idle.png")
const TEX_DIVER_SWIM := preload("res://assets/sprites/diving/PNG/player/player-swiming.png")

const DIVER_IDLE_FRAMES := 6
const DIVER_SWIM_FRAMES := 7
const DIVER_FRAME_SIZE := Vector2(80, 80)

## The diver art fills ~60% of its 80px frame, so a frame ~1.3x the tile edge puts
## the visible body at ~78% of the tile edge (swimming is drawn a little larger
## because the body is stretched out horizontally).
## Only this many tile rows are visible at once; the column scrolls to follow the
## diver, which keeps tiles big instead of shrinking the whole trench to fit.
const VISIBLE_ROWS := 6
const DIVER_ROWS_ABOVE := 2
const DIVER_LAND_SCALE := 1.3
const DIVER_SWIM_SCALE := 1.4
const DIVER_HALO_SHARE := 1.0
const MAX_EDGE_SHARE_OF_WIDTH := 0.4

@onready var _shaft_panel: PanelContainer = $ShaftPanel
@onready var _tile_host: Control = $ShaftPanel/InnerMargin/TileHost
@onready var _tile_map: TileMapLayer = $ShaftPanel/InnerMargin/TileHost/TileMap
@onready var _highlight_layer: Control = $ShaftPanel/InnerMargin/TileHost/HighlightLayer
@onready var _label_layer: Control = $ShaftPanel/InnerMargin/TileHost/LabelLayer
@onready var _hit_layer: Control = $ShaftPanel/InnerMargin/TileHost/HitLayer
@onready var _collapse_layer: Control = $ShaftPanel/InnerMargin/TileHost/CollapseLayer
@onready var _diver_halo: Panel = $ShaftPanel/InnerMargin/TileHost/DiverHalo
@onready var _diver_sprite: TextureRect = $ShaftPanel/InnerMargin/TileHost/DiverSprite

var _session: GameSession
var _destinations: Array[TurnPlanner.Destination] = []
var _cells_by_row: Dictionary = {}
var _hit_buttons: Dictionary = {}
var _highlights: Dictionary = {}
var _labels: Dictionary = {}
var _layout_rows: int = 1
var _scroll: float = 0.0
var _edge: float = 0.0
var _collapse_nodes: Array[TextureRect] = []
var _collapse_plan: CollapsePlan = null
var _collapse_time: float = 0.0
var _animated_plan: CollapsePlan = null

var _diver_row: float = 0.0
var _diver_tween: Tween = null
var _diver_atlas: AtlasTexture = null
var _anim_time: float = 0.0
var _swimming: bool = false
var _swim_dir: float = 1.0


func _ready() -> void:
	_style_shaft()
	_diver_atlas = AtlasTexture.new()
	_diver_atlas.atlas = TEX_DIVER_IDLE
	_diver_atlas.region = Rect2(Vector2.ZERO, DIVER_FRAME_SIZE)
	_diver_sprite.texture = _diver_atlas
	_style_halo()
	_tile_host.resized.connect(_layout)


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
	_layout()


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
	_swim_dir = 1.0 if target > _diver_row else -1.0
	var rows := absf(target - _diver_row)
	_diver_tween = create_tween()
	_diver_tween.tween_method(_place_diver, _diver_row, target, 0.2 + rows * 0.08) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_diver_tween.finished.connect(func() -> void:
		_swimming = false
		_place_diver(target))


func snap_diver_to_current() -> void:
	if _session == null or not is_node_ready():
		return
	if _diver_tween != null and _diver_tween.is_running():
		_diver_tween.kill()
	_swimming = false
	_place_diver(float(_current_row()))


func begin_collapse(plan: CollapsePlan) -> void:
	if plan == null or plan == _animated_plan:
		return
	_animated_plan = plan
	_collapse_plan = plan
	_collapse_time = 0.0
	snap_diver_to_current()
	refresh()
	_update_collapse_overlay()


func is_collapsing() -> bool:
	return _collapse_plan != null


func get_row_global_rect(row: int) -> Rect2:
	if _edge > 0.0 and row >= 0 and row < _layout_rows:
		var rect := _cell_global_rect(row)
		if get_column_global_rect().grow(1.0).encloses(rect):
			return rect
	return get_column_global_rect()


func get_column_global_rect() -> Rect2:
	return _shaft_panel.get_global_rect() if _shaft_panel != null else get_global_rect()


func tile_layer() -> TileMapLayer:
	return _tile_map


## TrenchTileset.Kind drawn on `row`, or -1 when the row is empty.
func tile_kind_at(row: int) -> int:
	var coords := _tile_map.get_cell_atlas_coords(Vector2i(0, row))
	for kind in TrenchTileset.ATLAS:
		if TrenchTileset.ATLAS[kind] == coords:
			return kind
	return -1


func get_diver_global_center() -> Vector2:
	return _diver_sprite.get_global_rect().get_center()


func get_cell_edge() -> float:
	return _edge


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


# --- geometry (all derived from the TileMapLayer cells) ----------------------------

func _cell_local_rect(row: int) -> Rect2:
	var tile_scale := _tile_map.scale.x
	var centre := _tile_map.position + _tile_map.map_to_local(Vector2i(0, row)) * tile_scale
	return Rect2(centre - Vector2(_edge, _edge) * 0.5, Vector2(_edge, _edge))


func _cell_global_rect(row: int) -> Rect2:
	var local := _cell_local_rect(row)
	return Rect2(_tile_host.get_global_transform() * local.position, local.size)


func _row_centre(row: float) -> Vector2:
	var lo := _cell_local_rect(0)
	return Vector2(lo.get_center().x, lo.get_center().y + row * _edge)


func _layout() -> void:
	if _tile_host == null or _tile_map == null:
		return
	var host := _tile_host.size
	if host.x <= 0.0 or host.y <= 0.0:
		return
	_edge = maxf(floorf(minf(host.y / float(VISIBLE_ROWS), host.x * MAX_EDGE_SHARE_OF_WIDTH)), 16.0)
	_tile_map.scale = Vector2.ONE * (_edge / float(TrenchTileset.TILE_PX))
	_place_diver(_diver_row)
	if _collapse_plan != null:
		_update_collapse_overlay()


## Rows scrolled off the top, following the diver so it stays ~2 rows below the top.
func _scroll_rows(diver_row: float) -> float:
	var span := maxi(_layout_rows - VISIBLE_ROWS, 0)
	return clampf(diver_row - float(DIVER_ROWS_ABOVE), 0.0, float(span))


func _position_rows(host: Vector2) -> void:
	_tile_map.position = Vector2(floorf((host.x - _edge) * 0.5), -_scroll * _edge)
	for row in _hit_buttons:
		var rect := _cell_local_rect(row)
		var btn: Button = _hit_buttons[row]
		btn.position = Vector2(0.0, rect.position.y)
		btn.size = Vector2(host.x, _edge)
		if _highlights.has(row):
			var hl: Panel = _highlights[row]
			hl.position = rect.position
			hl.size = rect.size
		if _labels.has(row):
			var lbl: Label = _labels[row]
			var x := rect.end.x + 8.0
			lbl.position = Vector2(x, rect.position.y)
			lbl.size = Vector2(maxf(host.x - x, 0.0), _edge)


func _place_diver(row: float) -> void:
	_diver_row = row
	if _edge <= 0.0:
		return
	_scroll = _scroll_rows(row)
	_position_rows(_tile_host.size)
	var edge := _edge * (DIVER_SWIM_SCALE if _swimming else DIVER_LAND_SCALE)
	_diver_sprite.size = Vector2(edge, edge)
	_diver_sprite.pivot_offset = _diver_sprite.size * 0.5
	_diver_sprite.rotation = _swim_dir * PI * 0.5 if _swimming else 0.0
	_diver_sprite.position = _row_centre(row) - _diver_sprite.size * 0.5
	var halo := _edge * DIVER_HALO_SHARE
	_diver_halo.size = Vector2(halo, halo)
	_diver_halo.position = _row_centre(row) - _diver_halo.size * 0.5


func _style_halo() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.62, 0.90, 1.0, 0.30)
	box.border_color = Color(0.80, 0.96, 1.0, 0.65)
	box.set_border_width_all(2)
	box.set_corner_radius_all(64)
	_diver_halo.add_theme_stylebox_override("panel", box)


func _style_shaft() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.06, 0.10, 0.22)
	box.border_color = UiKit.BRASS_DARK
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	_shaft_panel.add_theme_stylebox_override("panel", box)


# --- trench rows -------------------------------------------------------------------

func _rebuild_rows() -> void:
	for layer in [_hit_layer, _highlight_layer, _label_layer]:
		for child in layer.get_children():
			layer.remove_child(child)
			child.queue_free()
	_hit_buttons.clear()
	_highlights.clear()
	_labels.clear()
	_cells_by_row.clear()
	_tile_map.clear()
	var dive := _session.resolver()
	_layout_rows = TrenchLayout.total_rows(dive)
	if _collapse_plan != null:
		_layout_rows = maxi(_layout_rows, _collapse_plan.entries.size() + 1)
	var dest_by_row := {}
	for d in _destinations:
		dest_by_row[d.row] = d
	_add_row(0, null, dest_by_row.get(0, null))
	if _collapse_plan != null:
		return
	for cell in TrenchLayout.cells(dive):
		if cell.row > 0 and cell.column == TrenchLayout.CENTRE:
			_add_row(cell.row, cell, dest_by_row.get(cell.row, null))


func _add_row(row: int, cell: TrenchLayout.Cell, dest: TurnPlanner.Destination) -> void:
	var kind := TrenchTileset.Kind.SUB_BERTH if cell == null else TrenchTileset.kind_for(cell)
	_tile_map.set_cell(Vector2i(0, row), TrenchTileset.SOURCE_ID, TrenchTileset.atlas_coords(kind))
	_cells_by_row[row] = cell
	var focused := dest != null and _session.planner.is_focus(dest)
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state_name in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	var target_col := TrenchLayout.CENTRE
	btn.pressed.connect(func() -> void: row_tapped.emit(row, target_col))
	_hit_layer.add_child(btn)
	_hit_buttons[row] = btn
	var warn_sub := cell == null and TurnaroundWarning.pulses_submarine(HudModel.from(_session).warning)
	if dest != null or warn_sub:
		var hl := Panel.new()
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hl.add_theme_stylebox_override("panel", _highlight_style(dest, focused, warn_sub))
		_highlight_layer.add_child(hl)
		_highlights[row] = hl
	var text := _row_text(cell, dest, focused)
	if text != "":
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = text
		lbl.clip_text = true
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", UiKit.font_for(UiKit.SMALL))
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", _row_ink(cell, focused))
		lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.06, 0.95))
		lbl.add_theme_constant_override("outline_size", 4)
		_label_layer.add_child(lbl)
		_labels[row] = lbl


func _highlight_style(dest: TurnPlanner.Destination, focused: bool, warn_sub: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var colour := UiKit.GOLD
	if dest != null:
		var fill := PreviewHighlights.fill(dest.highlight)
		colour = Color.WHITE if focused else Color(fill.r, fill.g, fill.b, 1.0).lightened(0.2)
		box.bg_color = Color(fill.r, fill.g, fill.b, 0.30 if focused else 0.16)
	else:
		box.bg_color = Color(0, 0, 0, 0)
	if warn_sub and dest == null:
		colour = UiKit.GOLD
	box.border_color = colour
	box.set_border_width_all(3 if focused or warn_sub else 2)
	box.set_corner_radius_all(maxi(roundi(_edge * 0.19), 4))
	return box


func _row_ink(cell: TrenchLayout.Cell, focused: bool) -> Color:
	if focused:
		return Color.WHITE
	if cell == null:
		return UiKit.GOLD
	if cell.is_stack:
		return UiKit.GOLD
	if cell.dots > 0:
		return UiKit.DOT_COLOURS.get(cell.dots, UiKit.INK)
	return Color("#9DB6CC")


## Short, quiet side tag. Plain sand only speaks when it is a move target.
func _row_text(cell: TrenchLayout.Cell, dest: TurnPlanner.Destination, focused: bool) -> String:
	var tag := ""
	if cell == null:
		tag = "SUB  [SURFACE]" if dest != null else "SUB"
	elif cell.is_stack:
		tag = "STACK x%d (%d PTS)" % [cell.stack_count, cell.points]
	elif cell.dots > 0:
		if cell.points >= 0:
			tag = "%s RELIC %d PTS" % ["*".repeat(cell.dots), cell.points]
		else:
			tag = "%s RELIC" % "*".repeat(cell.dots)
	elif cell.has_coral:
		tag = "CORAL (+1 MOVE)"
	elif cell.has_vent:
		tag = "VENT (+2 O2)"
	elif cell.current_dir != 0:
		tag = "CURRENT %s" % ("DOWN" if cell.current_dir == Direction.DOWN else "UP")
	elif dest != null:
		tag = "SAND"
	if tag == "":
		return ""
	if focused:
		return "TAP AGAIN\n%s" % tag
	return tag


# --- collapse animation ------------------------------------------------------------

func _update_collapse_overlay() -> void:
	if _collapse_plan == null or _edge <= 0.0:
		return
	var frames := CollapseAnimation.frames(_collapse_plan, CollapseAnimation.progress_at(_collapse_time))
	while _collapse_nodes.size() < frames.size():
		var rect := TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		var atlas := AtlasTexture.new()
		atlas.atlas = _tile_atlas_texture()
		rect.texture = atlas
		_collapse_layer.add_child(rect)
		_collapse_nodes.append(rect)
	var top := _cell_local_rect(0)
	for i in _collapse_nodes.size():
		var node := _collapse_nodes[i]
		if i >= frames.size() or frames[i].alpha <= 0.01:
			node.visible = false
			continue
		var frame := frames[i]
		node.visible = true
		node.position = Vector2(top.position.x, top.position.y + frame.row * _edge)
		node.size = Vector2(_edge, _edge)
		node.modulate = Color(1, 1, 1, frame.alpha)
		var cell := TrenchLayout.Cell.new(frame.tile, frame.from_depth)
		cell.row = maxi(frame.from_depth, 1)
		(node.texture as AtlasTexture).region = TrenchTileset.region(TrenchTileset.kind_for(cell))


func _tile_atlas_texture() -> Texture2D:
	var source := _tile_map.tile_set.get_source(TrenchTileset.SOURCE_ID) as TileSetAtlasSource
	return source.texture


func _clear_collapse_overlay() -> void:
	for node in _collapse_nodes:
		_collapse_layer.remove_child(node)
		node.queue_free()
	_collapse_nodes.clear()
