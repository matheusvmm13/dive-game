class_name PlayColumn
extends Control

## Centered swim column for Tutorial Lesson 1. A one-wide TileMapLayer (the shared
## trench TileSet) draws the trench as a path of square rounded tiles, one per row;
## the diver swims over it and lands on the chosen cell. Cell rects (coach spotlight,
## tap targets, diver) all derive from the map's cell geometry, so they stay aligned
## across 1152x648, 1280x720, and 1920x1080.

signal row_tapped(row: int, column: int)

const DIVER_PLACEHOLDER_COLOR := Color(0.95, 0.78, 0.25)

const DIVER_IDLE_FRAMES := 6
const DIVER_SWIM_FRAMES := 7
const DIVER_FRAME_SIZE := Vector2(80, 80)

## The diver art fills ~60% of its 80px frame, so a frame ~1.3x the tile edge puts
## the visible body at ~78% of the tile edge (swimming is drawn a little larger
## because the body is stretched out horizontally).
## Only this many tile rows are visible at once; the column scrolls to follow the
## diver, which keeps tiles big instead of shrinking the whole trench to fit.
## Decorative terrain columns drawn each side of the swim column (clipped by the shaft).
const TERRAIN_COLS := 6
## How much of the floor row shows once the diver reaches the bottom of a long trench.
## Open water above row 0 where the submarine sits; it scrolls off as the diver descends.
const HEAD_ROWS := 0.8
const FLOOR_PEEK_ROWS := 0.6
## Solid rows under the last tile, so a short trench still ends on ground.
const FLOOR_ROWS := 4
## Share of the tile width a tap on the swim column accepts; terrain never takes taps.
const HIT_WIDTH_SHARE := 1.5
const SHAFT_RIM := Color("#8FE3F5")
const VISIBLE_ROWS := 6
## The window zooms out to fit every highlighted target and the diver, down to this
## tile size (rows); a longer reach than this scrolls toward the diver's side.
const MAX_VISIBLE_ROWS := 18
const REACH_MARGIN_ROWS := 0.5
const DIVER_ROWS_ABOVE := 2
const DIVER_LAND_SCALE := 1.3
const DIVER_SWIM_SCALE := 1.4
const DIVER_HALO_SHARE := 1.0
const MAX_EDGE_SHARE_OF_WIDTH := 0.4

@onready var _shaft_panel: PanelContainer = $ShaftPanel
@onready var _tile_host: Control = $ShaftPanel/InnerMargin/TileHost
@onready var _terrain_map: TileMapLayer = $ShaftPanel/InnerMargin/TileHost/TerrainMap
@onready var _terrain_rim: TerrainRim = $ShaftPanel/InnerMargin/TileHost/TerrainRim
@onready var _sub_art: SubmarineArt = $ShaftPanel/InnerMargin/TileHost/SubmarineArt
@onready var _tile_map: TileMapLayer = $ShaftPanel/InnerMargin/TileHost/TileMap
@onready var _highlight_layer: Control = $ShaftPanel/InnerMargin/TileHost/HighlightLayer
@onready var _label_layer: Control = $ShaftPanel/InnerMargin/TileHost/LabelLayer
@onready var _hit_layer: Control = $ShaftPanel/InnerMargin/TileHost/HitLayer
@onready var _collapse_layer: Control = $ShaftPanel/InnerMargin/TileHost/CollapseLayer
@onready var _diver_halo: Panel = $ShaftPanel/InnerMargin/TileHost/DiverHalo
@onready var _diver_sprite: TextureRect = $ShaftPanel/InnerMargin/TileHost/DiverSprite

var _session: GameSession
var _destinations: Array[TurnPlanner.Destination] = []
var _fork_rows: Dictionary = {}
var _hit_buttons: Dictionary = {}
var _highlights: Dictionary = {}
var _labels: Dictionary = {}
var _layout_rows: int = 1
var _view_rows: int = VISIBLE_ROWS
var _reach_lo: int = 0
var _reach_hi: int = 0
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
var _tex_idle: Texture2D = null
var _tex_swim: Texture2D = null


func _ready() -> void:
	_style_shaft()
	_tex_idle = _placeholder_sheet(DIVER_IDLE_FRAMES)
	_tex_swim = _placeholder_sheet(DIVER_SWIM_FRAMES)
	_diver_atlas = AtlasTexture.new()
	_diver_atlas.atlas = _tex_idle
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
	_destinations = []
	for d in _session.planner.destinations():
		if _session.tutorial.permits_row(d.row):
			_destinations.append(d)
	_fit_reach()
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


func get_row_global_rect(row: int, column: int = TrenchLayout.CENTRE) -> Rect2:
	if _edge > 0.0 and row >= 0 and row < _layout_rows:
		var rect := _cell_global_rect(row, column)
		if get_column_global_rect().grow(1.0).encloses(rect):
			return rect
	return get_column_global_rect()


func get_column_global_rect() -> Rect2:
	return _shaft_panel.get_global_rect() if _shaft_panel != null else get_global_rect()


func tile_layer() -> TileMapLayer:
	return _tile_map


func terrain_layer() -> TileMapLayer:
	return _terrain_map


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


## (row, column) of every highlighted tile: the targets the player may actually tap now.
func highlighted_cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for key in _highlights:
		if _highlights[key].visible and _is_destination(key):
			found.append(key)
	return found


func _is_destination(key: Vector2i) -> bool:
	for d in _destinations:
		if d.row == key.x and d.column == key.y:
			return true
	return false


## Rows the window currently shows (VISIBLE_ROWS normally, more while a card's reach
## is highlighted beyond that).
func view_rows() -> int:
	return _view_rows


## First and last row drawn completely inside the shaft.
func visible_row_range() -> Vector2i:
	var first := ceili(_scroll - HEAD_ROWS)
	var last := floori(_scroll - HEAD_ROWS + float(_view_rows)) - 1
	return Vector2i(first, last)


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


## A plain pixel diver (a rounded body and a visor) on a sheet of `frames` equal cells.
## The sprite sheets were removed from the repo; the art pass of M4 replaces this.
func _placeholder_sheet(frames: int) -> Texture2D:
	var cell := Vector2i(DIVER_FRAME_SIZE)
	var image := Image.create(cell.x * frames, cell.y, false, Image.FORMAT_RGBA8)
	var visor := Color(0.18, 0.27, 0.36)
	for frame in frames:
		var origin := frame * cell.x
		var bob := int(round(sin(float(frame) / float(frames) * TAU) * 2.0))
		for y in cell.y:
			for x in cell.x:
				var offset := Vector2(x - cell.x * 0.5, y - cell.y * 0.5 - bob)
				if Vector2(offset.x / 20.0, offset.y / 28.0).length() <= 1.0:
					image.set_pixel(origin + x, y, DIVER_PLACEHOLDER_COLOR)
				if Vector2(offset.x / 11.0, (offset.y + 12.0) / 8.0).length() <= 1.0:
					image.set_pixel(origin + x, y, visor)
	return ImageTexture.create_from_image(image)


func _tick_diver_sprite() -> void:
	if _diver_atlas == null:
		return
	var tex := _tex_swim if _swimming else _tex_idle
	var count := DIVER_SWIM_FRAMES if _swimming else DIVER_IDLE_FRAMES
	var fps := 10.0 if _swimming else 6.0
	if _diver_atlas.atlas != tex:
		_diver_atlas.atlas = tex
	var frame := int(floor(_anim_time * fps)) % count
	_diver_atlas.region = Rect2(frame * DIVER_FRAME_SIZE.x, 0.0, DIVER_FRAME_SIZE.x, DIVER_FRAME_SIZE.y)


func _current_row() -> int:
	return _session.run.trench.row_of(_session.resolver().depth)


## The lane column while the diver is inside a fork, the swim column otherwise.
func _diver_column() -> int:
	if _session == null:
		return TrenchLayout.CENTRE
	var depth := _session.resolver().depth
	for cell in TrenchLayout.cells(_session.resolver()):
		if cell.depth == depth and cell.on_route and cell.column != TrenchLayout.CENTRE:
			return cell.column
	return TrenchLayout.CENTRE


# --- geometry (all derived from the TileMapLayer cells) ----------------------------

func _cell_local_rect(row: int, column: int = TrenchLayout.CENTRE) -> Rect2:
	var tile_scale := _tile_map.scale.x
	var centre := _tile_map.position + _tile_map.map_to_local(Vector2i(column - TrenchLayout.CENTRE, row)) * tile_scale
	return Rect2(centre - Vector2(_edge, _edge) * 0.5, Vector2(_edge, _edge))


func _cell_global_rect(row: int, column: int = TrenchLayout.CENTRE) -> Rect2:
	var local := _cell_local_rect(row, column)
	return Rect2(_tile_host.get_global_transform() * local.position, local.size)


func _row_centre(row: float, column: int = TrenchLayout.CENTRE) -> Vector2:
	var lo := _cell_local_rect(0, column)
	return Vector2(lo.get_center().x, lo.get_center().y + row * _edge)


func _layout() -> void:
	if _tile_host == null or _tile_map == null:
		return
	var host := _tile_host.size
	if host.x <= 0.0 or host.y <= 0.0:
		return
	_edge = maxf(floorf(minf(host.y / float(_view_rows), host.x * MAX_EDGE_SHARE_OF_WIDTH)), 16.0)
	_tile_map.scale = Vector2.ONE * (_edge / float(TrenchTileset.TILE_PX))
	_terrain_map.scale = _tile_map.scale
	_place_diver(_diver_row)
	if _collapse_plan != null:
		_update_collapse_overlay()


## The rows that must be on screen: the diver and every highlighted target. The window
## zooms out to hold them (never past MAX_VISIBLE_ROWS) so no reachable tile hides.
func _fit_reach() -> void:
	var diver := _current_row()
	_reach_lo = diver
	_reach_hi = diver
	for d in _destinations:
		_reach_lo = mini(_reach_lo, d.row)
		_reach_hi = maxi(_reach_hi, d.row)
	var needed := ceili(float(_reach_hi - _reach_lo + 1) + REACH_MARGIN_ROWS)
	_view_rows = clampi(needed, VISIBLE_ROWS, MAX_VISIBLE_ROWS)


## Rows scrolled off the top, following the diver so it stays ~2 rows below the top, then
## nudged so the whole reach (when it fits) stays inside the window.
func _scroll_rows(diver_row: float) -> float:
	var span := maxf(float(_layout_rows - _view_rows) + FLOOR_PEEK_ROWS + HEAD_ROWS, 0.0)
	var follow := diver_row - float(DIVER_ROWS_ABOVE)
	if _destinations.is_empty() or not is_equal_approx(diver_row, float(_current_row())):
		return clampf(follow, 0.0, span)
	var lowest := float(_reach_hi + 1) + HEAD_ROWS - float(_view_rows)
	var highest := float(_reach_lo) + HEAD_ROWS
	if lowest <= highest:
		follow = clampf(follow, lowest, highest)
	return clampf(follow, 0.0, span)


func _position_rows(host: Vector2) -> void:
	_tile_map.position = Vector2(floorf((host.x - _edge) * 0.5), (HEAD_ROWS - _scroll) * _edge)
	_terrain_map.position = _tile_map.position
	_terrain_rim.terrain = _terrain_map
	_terrain_rim.edge = _edge
	_terrain_rim.skip_cols = TERRAIN_COLS
	_terrain_rim.path_col = 0
	_terrain_rim.position = Vector2.ZERO
	_sub_art.edge = _edge
	_sub_art.centre_x = _tile_map.position.x + _edge * 0.5
	_sub_art.berth_top = _tile_map.position.y
	_sub_art.queue_redraw()
	_terrain_rim.queue_redraw()
	for key in _hit_buttons:
		var rect := _cell_local_rect(key.x, key.y)
		var btn: Button = _hit_buttons[key]
		var hit_w := _edge * (1.0 if _fork_rows.has(key.x) else HIT_WIDTH_SHARE)
		btn.position = Vector2(rect.get_center().x - hit_w * 0.5, rect.position.y)
		btn.size = Vector2(hit_w, _edge)
		if _highlights.has(key):
			var hl: Panel = _highlights[key]
			hl.position = rect.position
			hl.size = rect.size
		if _labels.has(key):
			var lbl: Label = _labels[key]
			lbl.position = rect.position + Vector2(0.0, _edge * 0.04)
			lbl.size = Vector2(_edge * 0.92, _edge * 0.92)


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
	var at := _row_centre(row, _diver_column())
	_diver_sprite.position = at - _diver_sprite.size * 0.5
	var halo := _edge * DIVER_HALO_SHARE
	_diver_halo.size = Vector2(halo, halo)
	_diver_halo.position = at - _diver_halo.size * 0.5


func _style_halo() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.62, 0.90, 1.0, 0.30)
	box.border_color = Color(0.80, 0.96, 1.0, 0.65)
	box.set_border_width_all(2)
	box.set_corner_radius_all(64)
	_diver_halo.add_theme_stylebox_override("panel", box)


func _style_shaft() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.015, 0.05, 0.11, 0.86)
	box.border_color = SHAFT_RIM
	box.set_border_width_all(3)
	box.set_corner_radius_all(4)
	box.shadow_color = Color(0.0, 0.02, 0.06, 0.55)
	box.shadow_size = 10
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
	_fork_rows.clear()
	_tile_map.clear()
	var dive := _session.resolver()
	_layout_rows = TrenchLayout.total_rows(dive)
	if _collapse_plan != null:
		_layout_rows = maxi(_layout_rows, _collapse_plan.entries.size() + 1)
	var cells := TrenchLayout.cells(dive)
	for cell in cells:
		if cell.column != TrenchLayout.CENTRE:
			_fork_rows[cell.row] = true
	_build_terrain()
	var dest_by_cell := {}
	for d in _destinations:
		dest_by_cell[Vector2i(d.row, d.column)] = d
	_add_cell(0, TrenchLayout.CENTRE, null, dest_by_cell.get(Vector2i(0, TrenchLayout.CENTRE), null))
	if _collapse_plan != null:
		return
	for cell in cells:
		if cell.row > 0:
			_add_cell(cell.row, cell.column, cell, dest_by_cell.get(Vector2i(cell.row, cell.column), null))


func _add_cell(row: int, column: int, cell: TrenchLayout.Cell, dest: TurnPlanner.Destination) -> void:
	var key := Vector2i(row, column)
	var kind := TrenchTileset.Kind.SUB_BERTH if cell == null else TrenchTileset.kind_for(cell)
	_tile_map.set_cell(Vector2i(column - TrenchLayout.CENTRE, row), TrenchTileset.SOURCE_ID, TrenchTileset.atlas_coords(kind))
	var focused := dest != null and _session.planner.is_focus(dest)
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state_name in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	btn.pressed.connect(func() -> void: row_tapped.emit(row, column))
	_hit_layer.add_child(btn)
	_hit_buttons[key] = btn
	var warn_sub := cell == null and TurnaroundWarning.pulses_submarine(HudModel.from(_session).warning)
	if dest != null or warn_sub:
		var hl := Panel.new()
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hl.add_theme_stylebox_override("panel", _highlight_style(dest, focused, warn_sub))
		_highlight_layer.add_child(hl)
		_highlights[key] = hl
	var badge := _badge_text(cell)
	if badge != "":
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = badge
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		lbl.add_theme_font_override("font", UiKit.number_font())
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.09, 1.0))
		lbl.add_theme_constant_override("outline_size", 6)
		_label_layer.add_child(lbl)
		_labels[key] = lbl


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


## Trench text stays out of the way: the tile art carries the kind, and only a
## known score (Sonar-revealed relic or Ruin Stack) gets a number on the tile.
func _badge_text(cell: TrenchLayout.Cell) -> String:
	if cell == null or cell.points < 0:
		return ""
	return str(cell.points)


# --- decorative terrain ------------------------------------------------------------

## Rough rock / sand walls hugging the swim column, so the path reads as carved
## through the trench. The inner edge wobbles by row (stable hash, so it does not
## shimmer while scrolling) and the floor row closes the shaft under the last tile.
func _build_terrain() -> void:
	_terrain_map.clear()
	var authored: LevelData = _session.level_data if _session != null else null
	for row in range(0, _layout_rows):
		if authored != null and authored.row_has_walls(row):
			_place_authored_walls(authored, row)
			continue
		for side in [-1, 1]:
			var inner := _wall_inner_edge(row, side)
			for step in range(inner, TERRAIN_COLS + 1):
				var kind := _wall_kind(row, side, step, step == inner)
				_terrain_map.set_cell(Vector2i(side * step, row), TrenchTileset.SOURCE_ID, TrenchTileset.atlas_coords(kind))
	for depth in FLOOR_ROWS:
		for col in range(-TERRAIN_COLS, TERRAIN_COLS + 1):
			var kind := TrenchTileset.Kind.WALL_ROCK if depth == 0 else TrenchTileset.Kind.WALL_DEEP
			if depth == 0 and UiKit.noise(col * 23 + 4) < 0.25:
				kind = TrenchTileset.Kind.WALL_SAND
			_terrain_map.set_cell(Vector2i(col, _layout_rows + depth), TrenchTileset.SOURCE_ID, TrenchTileset.atlas_coords(kind))


## Walls painted on the level's Walls layer win over the noise on their row; rows with
## nothing painted keep the noise fallback.
func _place_authored_walls(authored: LevelData, row: int) -> void:
	for col in range(-TERRAIN_COLS, TERRAIN_COLS + 1):
		var kind := authored.wall_at(Vector2i(col, row))
		if kind >= 0:
			_terrain_map.set_cell(Vector2i(col, row), TrenchTileset.SOURCE_ID, TrenchTileset.atlas_coords(kind))


## First terrain column from the path: 1 hugs the swim tile, 2 leaves a water gap.
func _wall_inner_edge(row: int, side: int) -> int:
	if _fork_rows.has(row):
		return 2
	return 2 if UiKit.noise(row * 13 + side * 7 + 3) < 0.38 else 1


## Mostly plain rock; moss and sand gather in runs of a few rows along the walls
## (a coarse per-band zone) instead of being sprinkled tile by tile.
func _wall_kind(row: int, side: int, step: int, on_edge: bool) -> int:
	var n := UiKit.noise(row * 31 + step * 17 + side * 5 + 11)
	var band := floori(float(row) / 3.0)
	var zone := UiKit.noise(band * 7 + side * 13 + 5)
	if step >= 3:
		return TrenchTileset.Kind.WALL_DEEP if n < 0.75 else TrenchTileset.Kind.WALL_ROCK
	if zone < 0.22 and n < (0.7 if on_edge else 0.25):
		return TrenchTileset.Kind.WALL_MOSS
	if zone > 0.8 and n < (0.55 if on_edge else 0.25):
		return TrenchTileset.Kind.WALL_SAND
	return TrenchTileset.Kind.WALL_ROCK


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
