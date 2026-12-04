class_name PlayColumn
extends Control

## The shaft of the Dive screen (ART_BIBLE 4). One `Tile` scene per ledge, placed by the
## seeded `TrenchLayout`; wall props, fish and the submarine behind them. The camera
## follows the diver and zooms out in integer steps (1, 0.5, 0.25) so every ledge a
## card can reach stays on screen. Preview signals sit on the ledge lip.

signal row_tapped(row: int, column: int)
signal tile_hovered(view: TileView, rect: Rect2)
signal tile_unhovered

const TILE_SCENE := preload("res://src/ui/components/Tile.tscn")
const ZOOM_STEPS: Array[float] = [1.0, 0.5, 0.25]
const LEDGE_PX := 64
const HEAD_WORLD := 118.0
const ABOVE_WORLD := 112.0
const BELOW_WORLD := 24.0
const HEAD_EXTRA := 40.0
const BERTH_FOOT := 34.0
const REACH_MARGIN := 20.0
const MIN_HIT_PX := 28.0
const DIVER_SIZE := Vector2(32, 38)

@onready var _shaft_panel: PanelContainer = $ShaftPanel
@onready var _tile_host: Control = $ShaftPanel/InnerMargin/TileHost
@onready var _walls: WallProps = $ShaftPanel/InnerMargin/TileHost/WallProps
@onready var _dim: DitherOverlay = $ShaftPanel/InnerMargin/TileHost/DitherOverlay
@onready var _sub_art: SubmarineArt = $ShaftPanel/InnerMargin/TileHost/SubmarineArt
@onready var _ledges: Control = $ShaftPanel/InnerMargin/TileHost/Ledges
@onready var _berth_ring: Panel = $ShaftPanel/InnerMargin/TileHost/BerthRing
@onready var _collapse_layer: Control = $ShaftPanel/InnerMargin/TileHost/CollapseLayer
@onready var _diver: CharacterView = $ShaftPanel/InnerMargin/TileHost/Diver
@onready var _scan_ring: ScanRing = $ShaftPanel/InnerMargin/TileHost/ScanRing
@onready var _hit_layer: Control = $ShaftPanel/InnerMargin/TileHost/HitLayer

var _session: GameSession
var _destinations: Array[TurnPlanner.Destination] = []
var _views: Dictionary = {}
var _tiles: Dictionary = {}
var _hits: Dictionary = {}
var _revealed_before: Dictionary = {}
var _fresh_reveals: Array[Vector2i] = []
var _lit: Dictionary = {}
var _layout_rows: int = 1
var _seed: int = 1
var _stratum: StringName = &""
var _zoom: float = 1.0
var _cam_y: float = -HEAD_WORLD
var _diver_pos: Vector2 = Vector2.ZERO
var _diver_tween: Tween = null
var _moving: bool = false
var _diver_lift: float = 0.0
var _last_row: int = 0
var _ghosts: Array[TextureRect] = []
var _collapse_plan: CollapsePlan = null
var _collapse_time: float = 0.0
var _animated_plan: CollapsePlan = null
var _shake_tween: Tween = null


func _ready() -> void:
	_tile_host.resized.connect(_layout)


func bind(session: GameSession) -> void:
	_session = session
	_collapse_plan = null
	_animated_plan = null
	_revealed_before.clear()
	_clear_rows()
	refresh()
	_diver_pos = _foot_world(_current_row(), _diver_column())
	_last_row = _current_row()
	_layout()


func refresh() -> void:
	if _session == null or not is_node_ready():
		return
	_destinations = []
	for d in _session.planner.destinations():
		if _session.tutorial.permits_row(d.row):
			_destinations.append(d)
	_seed = _session.run.state.stratum_seed
	var stratum := StratumView.id_from_name(HudModel.from(_session).stratum_name)
	if stratum == &"":
		stratum = &"shallows"
	_rebuild_rows(stratum)
	_dim.set_depth(_session.resolver().depth, _session.run.trench.length())
	_layout()


## Plays the turn on the diver: the move (hop or dive), then the states that
## `CharacterMotion` lists for what the turn did.
func animate_diver_to_current(report: TurnReport = null, cues: Array[int] = []) -> Dictionary:
	if _session == null or not is_node_ready():
		return {}
	var row := _current_row()
	var target := _foot_world(row, _diver_column())
	var start := _diver_pos
	var rows := absi(row - _last_row)
	var moved := not start.is_equal_approx(target)
	_last_row = row
	var landed_on := tile_id_at(row, _diver_column())
	var after := CharacterMotion.after_states(report, cues, moved, landed_on)
	var played := {"rows": rows, "landed_on": landed_on if moved else &"", "land_in": 0.0}
	if _diver_tween != null and _diver_tween.is_running():
		_diver_tween.kill()
	_diver_lift = 0.0
	if not MotionSetting.enabled:
		_diver_pos = target
		_diver.stretch(1.0)
		_diver.face(0)
		_diver.play_state(after[0] if not after.is_empty() else CharacterMotion.IDLE)
		_layout()
		if not after.is_empty():
			_diver_tween = create_tween()
			_diver_tween.tween_interval(0.1)
			_diver_tween.tween_callback(_diver.idle)
		return played
	var kind := CharacterMotion.travel_kind(rows, moved)
	_diver_tween = create_tween()
	if kind != CharacterMotion.Travel.NONE:
		_moving = true
		var dx := target.x - start.x
		_diver_tween.tween_callback(_diver.face.bind(0 if absf(dx) < 1.0 else (1 if dx > 0.0 else -1)))
		if kind == CharacterMotion.Travel.HOP:
			_append_hop(start, target)
		else:
			_append_dive(start, target, rows)
		_diver_tween.tween_callback(func() -> void:
			_moving = false
			_diver_pos = target
			_diver_lift = 0.0
			_diver.stretch(1.0)
			_diver.face(0)
			_diver.burst(CharacterMotion.burst_strength(maxi(rows, 1)))
			shake(JuiceTable.shake_px(JuiceTable.LAND, rows))
			_layout())
	for state in after:
		_diver_tween.tween_callback(_diver.play_state.bind(state))
		_diver_tween.tween_callback(shake.bind(_state_shake(state, landed_on)))
		_diver_tween.tween_interval(CharacterMotion.state_seconds(state))
	_diver_tween.tween_callback(_diver.idle)
	played["land_in"] = CharacterMotion.travel_seconds(kind, rows)
	return played


static func _state_shake(state: StringName, landed_on: StringName) -> float:
	if state == CharacterMotion.SMASH:
		return JuiceTable.shake_px(JuiceTable.CORAL_SMASH)
	if state == CharacterMotion.HURT and landed_on == &"cable_snag":
		return JuiceTable.shake_px(JuiceTable.CABLE_TUG)
	if state == CharacterMotion.DROWN:
		return JuiceTable.shake_px(JuiceTable.BLACKOUT)
	return 0.0


## The bubbles at the helmet when a cartridge arrives from the belt.
func burst_at_diver(strength: int = 1) -> void:
	_diver.burst(strength)


## Camera shake of the shaft (ART_BIBLE 12): `px` pixels, decaying over 0.25 s. The shake toggle
## off, or the motion toggle off, plays nothing.
func shake(px: float) -> void:
	if px <= 0.0 or not MotionSetting.shakes() or not is_node_ready():
		return
	if _shake_tween != null and _shake_tween.is_running():
		_shake_tween.kill()
	_shake_tween = create_tween()
	for step in 4:
		var strength := px * (1.0 - step / 4.0)
		_shake_tween.tween_property(_shaft_panel, "position", Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * strength, 0.04)
	_shake_tween.tween_property(_shaft_panel, "position", Vector2.ZERO, 0.04)


func get_tile_global_center(row: int, column: int = TrenchLayout.CENTRE) -> Vector2:
	return get_row_global_rect(row, column).get_center()


func fresh_reveal_keys() -> Array[Vector2i]:
	return _fresh_reveals


func _append_hop(start: Vector2, target: Vector2) -> void:
	var arc := CharacterMotion.arc_height(start.distance_to(target))
	var total := CharacterMotion.HOP_RISE + CharacterMotion.HOP_FALL
	var rise_share := CharacterMotion.HOP_RISE / total
	_diver_tween.tween_callback(_diver.play_state.bind(CharacterMotion.HOP))
	_diver_tween.tween_method(func(t: float) -> void:
		_diver_pos = start.lerp(target, t)
		if t < rise_share:
			var u := t / rise_share
			_diver_lift = arc * (1.0 - (1.0 - u) * (1.0 - u))
		else:
			if _diver.state != CharacterMotion.FALL:
				_diver.play_state(CharacterMotion.FALL)
			var v := (t - rise_share) / (1.0 - rise_share)
			_diver_lift = arc * (1.0 - v * v)
		_layout(), 0.0, 1.0, total)


func _append_dive(start: Vector2, target: Vector2, rows: int) -> void:
	_diver_tween.tween_callback(func() -> void:
		_diver.play_state(CharacterMotion.FALL)
		_diver.stretch(CharacterMotion.DIVE_STRETCH))
	_diver_tween.tween_method(func(t: float) -> void:
		_diver_pos = start.lerp(target, t)
		_layout(), 0.0, 1.0, CharacterMotion.travel_seconds(CharacterMotion.Travel.DIVE, rows))


func snap_diver_to_current() -> void:
	if _session == null or not is_node_ready():
		return
	if _diver_tween != null and _diver_tween.is_running():
		_diver_tween.kill()
	_moving = false
	_diver_lift = 0.0
	_diver.idle()
	_diver_pos = _foot_world(_current_row(), _diver_column())
	_last_row = _current_row()
	_layout()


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


## The scan sweep: a gold ring from the diver, then the flare of each tile it revealed.
func play_scan() -> void:
	if _session == null or not is_node_ready():
		return
	var origin := _to_host(_diver_pos + Vector2(0, -DIVER_SIZE.y * 0.5))
	var reach := 140.0 * _zoom
	for key in _fresh_reveals:
		if _tiles.has(key):
			var tile: Tile = _tiles[key]
			reach = maxf(reach, origin.distance_to(tile.screen_rect().get_center()))
	for key in _tiles:
		var view: TileView = _views[key]
		if view.tile_id == &"silt_cloud" and view.dots == 0 and _near_diver(key):
			reach = maxf(reach, origin.distance_to((_tiles[key] as Tile).screen_rect().get_center()))
	_scan_ring.play(origin, reach)
	for key in _fresh_reveals:
		if not _tiles.has(key):
			continue
		var tile: Tile = _tiles[key]
		var distance := origin.distance_to(tile.screen_rect().get_center())
		tile.play_reveal(Tile.SCAN_SECONDS * distance / maxf(reach, 1.0))
	_fresh_reveals.clear()


func tile_node(row: int, column: int = TrenchLayout.CENTRE) -> Tile:
	return _tiles.get(Vector2i(row, column), null)


func tile_id_at(row: int, column: int = TrenchLayout.CENTRE) -> StringName:
	var view: TileView = _views.get(Vector2i(row, column), null)
	return view.tile_id if view != null else &""


func zoom() -> float:
	return _zoom


func get_row_global_rect(row: int, column: int = TrenchLayout.CENTRE) -> Rect2:
	var tile: Tile = _tiles.get(Vector2i(row, column), null)
	if row == 0:
		return _global_of(_berth_rect())
	if tile != null:
		var rect := _global_of(tile.screen_rect())
		if get_column_global_rect().grow(1.0).encloses(rect):
			return rect
	return get_column_global_rect()


func get_column_global_rect() -> Rect2:
	return _shaft_panel.get_global_rect() if _shaft_panel != null else get_global_rect()


func get_diver_global_center() -> Vector2:
	return _diver.global_centre()


func get_cell_edge() -> float:
	return LEDGE_PX * _zoom


func highlighted_cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for d in _destinations:
		var key := Vector2i(d.row, d.column)
		if _lit.get(key, Tile.Lit.NONE) != Tile.Lit.NONE:
			found.append(key)
	return found


## First and last row drawn completely inside the shaft.
func visible_row_range() -> Vector2i:
	var host := _tile_host.size
	var first := -1
	var last := -1
	for key in _tiles:
		var rect: Rect2 = (_tiles[key] as Tile).screen_rect()
		if rect.position.y >= 0.0 and rect.end.y <= host.y:
			first = key.x if first < 0 else mini(first, key.x)
			last = maxi(last, key.x)
	return Vector2i(first, last)


func _process(delta: float) -> void:
	if not visible:
		return
	if _collapse_plan != null and _session != null and not _session.run.state.hand.has_pending_offer():
		_collapse_time += delta
		_update_collapse_overlay()
		if CollapseAnimation.is_finished(_collapse_time):
			_collapse_plan = null
			_clear_ghosts()
			refresh()


func _current_row() -> int:
	return _session.run.trench.row_of(_session.resolver().depth)


func _diver_column() -> int:
	if _session == null:
		return TrenchLayout.CENTRE
	var depth := _session.resolver().depth
	for cell in TrenchLayout.cells(_session.resolver()):
		if cell.depth == depth and cell.on_route and cell.column != TrenchLayout.CENTRE:
			return cell.column
	return TrenchLayout.CENTRE


func _near_diver(key: Vector2i) -> bool:
	return absi(key.x - _current_row()) <= 3


# --- geometry: world pixels, y down from the top of the berth ledge ----------------

func _to_host(world: Vector2) -> Vector2:
	return Vector2(_tile_host.size.x * 0.5 + world.x * _zoom, (world.y - _cam_y) * _zoom)


func _foot_world(row: int, column: int) -> Vector2:
	var view: TileView = _views.get(Vector2i(row, column), null)
	var stand := Vector2(view.stand) if view != null else Vector2(32, 34)
	return Vector2(TrenchLayout.cell_x(_seed, row, column) - 32.0 + stand.x, TrenchLayout.row_y(_seed, row) + stand.y)


func _berth_rect() -> Rect2:
	return Rect2(_to_host(Vector2(-32, 0)), Vector2(LEDGE_PX, LEDGE_PX) * _zoom)


func _global_of(local: Rect2) -> Rect2:
	return Rect2(_tile_host.get_global_rect().position + local.position, local.size)


func _fit_zoom() -> float:
	var diver_row := _current_row()
	var lo := diver_row
	var hi := diver_row
	for d in _destinations:
		lo = mini(lo, d.row)
		hi = maxi(hi, d.row)
	var span := float(TrenchLayout.row_y(_seed, hi) - TrenchLayout.row_y(_seed, lo)) + LEDGE_PX + REACH_MARGIN * 2.0 + 16.0
	for step in ZOOM_STEPS:
		if span * step <= _tile_host.size.y:
			return step
	return ZOOM_STEPS[ZOOM_STEPS.size() - 1]


func _camera_top() -> float:
	var host_world := _tile_host.size.y / _zoom
	var follow := _diver_pos.y - ABOVE_WORLD - HEAD_EXTRA * clampf(1.0 - (_diver_pos.y - BERTH_FOOT) / 112.0, 0.0, 1.0)
	var top := follow
	if not _destinations.is_empty() and not _moving:
		var lo := _current_row()
		var hi := lo
		for d in _destinations:
			lo = mini(lo, d.row)
			hi = maxi(hi, d.row)
		var reach_top := float(TrenchLayout.row_y(_seed, lo)) - REACH_MARGIN
		var reach_bottom := float(TrenchLayout.row_y(_seed, hi)) + LEDGE_PX + REACH_MARGIN + 16.0
		top = minf(follow, reach_top)
		if top + host_world < reach_bottom:
			top = reach_bottom - host_world
	var floor_bottom := float(_walls.floor_y()) + BELOW_WORLD
	return clampf(top, -HEAD_WORLD, maxf(floor_bottom - host_world, -HEAD_WORLD))


func _layout() -> void:
	if _tile_host == null or _session == null or _tile_host.size.x <= 0.0 or _tile_host.size.y <= 0.0:
		return
	_zoom = _fit_zoom()
	_cam_y = _camera_top()
	_walls.set_view(_zoom, _cam_y)
	for key in _tiles:
		var tile: Tile = _tiles[key]
		tile.position = _to_host(Vector2(TrenchLayout.cell_x(_seed, key.x, key.y) - 32.0, TrenchLayout.row_y(_seed, key.x)))
		tile.set_zoom(_zoom)
		var hit: Button = _hits[key]
		var rect := tile.screen_rect()
		var side := maxf(rect.size.x, MIN_HIT_PX)
		hit.size = Vector2(side, maxf(rect.size.y, MIN_HIT_PX))
		hit.position = rect.get_center() - hit.size * 0.5
	var berth := _berth_rect()
	_sub_art.edge = 47.4 * _zoom
	_sub_art.centre_x = berth.get_center().x
	_sub_art.berth_top = berth.position.y - 8.0 * _zoom
	_sub_art.apply_layout()
	_berth_ring.position = berth.position + Vector2(8, 0) * _zoom
	_berth_ring.size = Vector2(48, 24) * _zoom
	var feet := _to_host(_diver_pos)
	_diver.scale = Vector2(_zoom, _zoom)
	_diver.position = feet - Vector2(DIVER_SIZE.x * 0.5, DIVER_SIZE.y + _diver_lift) * _zoom
	_update_collapse_overlay()


# --- ledges -------------------------------------------------------------------------

func _clear_rows() -> void:
	for key in _tiles:
		(_tiles[key] as Tile).queue_free()
		(_hits[key] as Button).queue_free()
	_tiles.clear()
	_hits.clear()
	_views.clear()
	_lit.clear()


func _rebuild_rows(stratum: StringName) -> void:
	var dive := _session.resolver()
	var rows := TrenchLayout.total_rows(dive)
	if _collapse_plan != null:
		rows = maxi(rows, _collapse_plan.entries.size() + 1)
	var changed := stratum != _stratum or rows != _layout_rows
	_stratum = stratum
	_layout_rows = rows
	if changed:
		_clear_rows()
		_walls.configure(stratum, _seed, rows - 1)
	var dest_by_cell := {}
	for d in _destinations:
		dest_by_cell[Vector2i(d.row, d.column)] = d
	var wanted := {}
	var now_revealed := {}
	if _collapse_plan == null:
		for cell in TrenchLayout.cells(dive):
			if cell.row > 0:
				var key := Vector2i(cell.row, cell.column)
				wanted[key] = cell
	_fresh_reveals.clear()
	for key in _tiles.keys():
		if key.x > 0 and not wanted.has(key):
			(_tiles[key] as Tile).queue_free()
			(_hits[key] as Button).queue_free()
			_tiles.erase(key)
			_hits.erase(key)
			_views.erase(key)
			_lit.erase(key)
	for key in wanted:
		var cell: TrenchLayout.Cell = wanted[key]
		var view := TileView.for_cell(cell, stratum)
		_views[key] = view
		now_revealed[key] = cell.revealed and cell.dots > 0
		if not _tiles.has(key):
			_add_tile(key)
		var tile: Tile = _tiles[key]
		tile.set_model(view)
		if now_revealed[key] and not _revealed_before.get(key, false) and _revealed_before.has(key):
			_fresh_reveals.append(key)
		var dest: TurnPlanner.Destination = dest_by_cell.get(key, null)
		var focused := dest != null and _session.planner.is_focus(dest)
		var lit := dest.highlight if dest != null else Tile.Lit.NONE
		_lit[key] = lit
		tile.set_lit(lit, focused)
	_revealed_before = now_revealed
	_views[Vector2i(0, TrenchLayout.CENTRE)] = TileView.for_cell(null, stratum)
	var warn_sub := TurnaroundWarning.pulses_submarine(HudModel.from(_session).warning)
	var berth_dest: TurnPlanner.Destination = dest_by_cell.get(Vector2i(0, TrenchLayout.CENTRE), null)
	_berth_ring.visible = warn_sub
	_ensure_berth_hit()
	var berth_key := Vector2i(0, TrenchLayout.CENTRE)
	var berth_lit := berth_dest.highlight if berth_dest != null else Tile.Lit.NONE
	_lit[berth_key] = berth_lit
	(_tiles[berth_key] as Tile).set_lit(berth_lit, berth_dest != null and _session.planner.is_focus(berth_dest))


func _add_tile(key: Vector2i) -> void:
	var tile: Tile = TILE_SCENE.instantiate()
	_ledges.add_child(tile)
	_tiles[key] = tile
	_hits[key] = _make_hit(key)


func _make_hit(key: Vector2i) -> Button:
	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state_name in ["normal", "hover", "pressed", "focus"]:
		hit.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	hit.pressed.connect(func() -> void: row_tapped.emit(key.x, key.y))
	hit.mouse_entered.connect(func() -> void: _hover(key))
	hit.mouse_exited.connect(func() -> void: tile_unhovered.emit())
	_hit_layer.add_child(hit)
	return hit


func _ensure_berth_hit() -> void:
	var key := Vector2i(0, TrenchLayout.CENTRE)
	if _hits.has(key):
		return
	_hits[key] = _make_hit(key)
	var tile := TILE_SCENE.instantiate() as Tile
	_ledges.add_child(tile)
	tile.set_model(_views[key])
	_tiles[key] = tile


func _hover(key: Vector2i) -> void:
	var view: TileView = _views.get(key, null)
	if view == null:
		return
	var tile: Tile = _tiles[key]
	var rect := _global_of(tile.screen_rect()) if key.x > 0 else _global_of(_berth_rect())
	tile_hovered.emit(view, rect)


# --- collapse animation ---------------------------------------------------------------

func _update_collapse_overlay() -> void:
	if _collapse_plan == null or _tile_host == null:
		return
	var frames := CollapseAnimation.frames(_collapse_plan, CollapseAnimation.progress_at(_collapse_time))
	while _ghosts.size() < frames.size():
		var rect := TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_collapse_layer.add_child(rect)
		_ghosts.append(rect)
	for i in _ghosts.size():
		var node := _ghosts[i]
		if i >= frames.size() or frames[i].alpha <= 0.01:
			node.visible = false
			continue
		var frame := frames[i]
		var cell := TrenchLayout.Cell.new(frame.tile, frame.from_depth)
		cell.row = maxi(frame.from_depth, 1)
		var view := TileView.for_cell(cell, _stratum)
		node.texture = view.sprite
		node.visible = true
		node.position = _to_host(Vector2(TrenchLayout.cell_x(_seed, frame.row, TrenchLayout.CENTRE) - 32.0, TrenchLayout.row_y(_seed, frame.row)))
		node.size = Vector2(LEDGE_PX, LEDGE_PX) * _zoom
		node.modulate = Color(1, 1, 1, frame.alpha)


func _clear_ghosts() -> void:
	for node in _ghosts:
		_collapse_layer.remove_child(node)
		node.queue_free()
	_ghosts.clear()
