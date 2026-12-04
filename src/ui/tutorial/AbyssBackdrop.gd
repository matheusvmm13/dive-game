class_name AbyssBackdrop
extends Control

## Full-bleed underwater backdrop built from repo `assets/` images, darkened by a Darken
## layer so the bright tile path stays the focus. Reacts subtly to depth and the
## critical-oxygen vignette.
##
## Layout: the far scene is one native-size band pinned to the top and the seabed one
## band pinned to the bottom; both tile across the width only. The `deep` base fill
## shows between them, so no layer repeats vertically into stripes. The water and
## midground layers stay hidden until a level supplies a texture for them, and then
## tile in both axes.

const DARKEN_BASE := 0.10
const DARKEN_PER_DEPTH := 0.015

const TEX_FAR := preload("res://assets/sprites/backdrops/backdrop_shallows_far_256x192.png")
const TEX_SAND := preload("res://assets/sprites/backdrops/backdrop_shallows_mid_256x192.png")
const TEX_BUBBLES := preload("res://assets/sprites/fx/fx_bubbles_92x40.png")

const BUBBLE_COUNT := 5
const SEABED_RISE := 120.0
const PROP_SINK := 24.0
const PROP_X := [40.0, 170.0, 1070.0]

@onready var _base_fill: ColorRect = $BaseFill
@onready var _far_layer: TextureRect = $FarLayer
@onready var _water_layer: TextureRect = $WaterLayer
@onready var _mid_layer: TextureRect = $MidgroundLayer
@onready var _sand_layer: TextureRect = $SeabedLayer
@onready var _silhouette: TextureRect = $SilhouetteLayer
@onready var _props_row: Control = $PropsRow
@onready var _bubbles_root: Control = $Bubbles
@onready var _darken_rect: ColorRect = $Darken
@onready var _vignette_rect: ColorRect = $Vignette

var _depth: float = 0.0
var _vignette: float = 0.0
var _time: float = 0.0
var _bubbles: Array[Dictionary] = []
var _extra_nodes: Array[TextureRect] = []
var _extra_drift: Array[float] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tile(_far_layer)
	_tile(_water_layer)
	_tile(_mid_layer)
	_tile(_sand_layer)
	_set_band(_far_layer, TEX_FAR, true)
	_set_band(_sand_layer, TEX_SAND, false)
	_set_full(_water_layer, null)
	_set_full(_mid_layer, null)
	_spawn_bubbles()
	_apply_palette()


## Swap in the textures a level authored for its backdrop layers; empty slots keep the
## default art.
func apply_level(data: LevelData) -> void:
	if data == null:
		return
	if data.far_layer != null:
		_set_band(_far_layer, data.far_layer, true)
	if data.water_layer != null:
		_set_full(_water_layer, data.water_layer)
	if data.midground_layer != null:
		_set_full(_mid_layer, data.midground_layer)
	if data.seabed_layer != null:
		_set_band(_sand_layer, data.seabed_layer, false)
	_clear_extra_layers()
	for layer in data.extra_layers:
		if layer != null and layer.texture != null:
			_add_extra_layer(layer)
	_apply_drift()


## Swap in the art of one stratum: its far and mid layers, the story silhouette on the
## seabed and the 3 story props. An unknown id leaves the current art.
func apply_stratum(id: StringName) -> void:
	var layers := StratumView.layers(id)
	if layers.is_empty():
		return
	_set_band(_far_layer, layers.far, true)
	_set_band(_sand_layer, layers.mid, false)
	var floor_y := minf(float(layers.mid.get_height()), SEABED_RISE)
	_place(_silhouette, layers.silhouette, 360.0, floor_y)
	var props: Array = layers.props
	for i in 3:
		var rect: TextureRect = _props_row.get_child(i)
		_place(rect, props[i] if i < props.size() else null, PROP_X[i], floor_y)


func _place(rect: TextureRect, tex: Texture2D, x: float, floor_y: float) -> void:
	rect.texture = tex
	rect.visible = tex != null
	if tex == null:
		return
	var tex_size := tex.get_size()
	rect.stretch_mode = TextureRect.STRETCH_KEEP
	rect.anchor_left = 0.0
	rect.anchor_right = 0.0
	rect.anchor_top = 1.0
	rect.anchor_bottom = 1.0
	rect.offset_left = x
	rect.offset_right = x + tex_size.x
	rect.offset_top = -floor_y - tex_size.y + PROP_SINK
	rect.offset_bottom = -floor_y + PROP_SINK


func _clear_extra_layers() -> void:
	for node in _extra_nodes:
		node.queue_free()
	_extra_nodes.clear()
	_extra_drift.clear()


func _add_extra_layer(layer: BackdropLayer) -> void:
	var rect := TextureRect.new()
	rect.texture = layer.texture
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate = layer.tint
	_tile(rect)
	if layer.placement == BackdropLayer.Placement.BOTTOM:
		rect.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		rect.grow_vertical = Control.GROW_DIRECTION_BEGIN
		rect.offset_top = -float(layer.texture.get_height())
	else:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.offset_bottom = BackdropLayer.DRIFT_LIMIT
	add_child(rect)
	move_child(rect, _mid_layer.get_index() + 1 + _extra_nodes.size())
	_extra_nodes.append(rect)
	_extra_drift.append(layer.drift)


func _apply_drift() -> void:
	for i in _extra_nodes.size():
		_extra_nodes[i].position.y = _drift_offset(_extra_drift[i], _depth)


## Upward shift of a layer at `depth_row`, held to the limit so its edge never shows.
static func _drift_offset(drift: float, depth_row: float) -> float:
	return -minf(drift * depth_row, BackdropLayer.DRIFT_LIMIT)


func set_depth_and_alert(depth_row: float, oxygen_vignette: float) -> void:
	_depth = maxf(depth_row, 0.0)
	_vignette = clampf(oxygen_vignette, 0.0, 1.0)
	if is_node_ready():
		_apply_palette()
		_apply_drift()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var h := maxf(size.y, 720.0)
	for entry in _bubbles:
		var node: TextureRect = entry.node
		entry.y -= entry.speed * delta
		if entry.y < -44.0:
			entry.y = h + 20.0
		node.position = Vector2(entry.x + sin(_time * entry.sway + entry.phase) * 8.0, entry.y)
	if _vignette > 0.0:
		var pulse := 0.5 + 0.5 * sin(_time * 6.5)
		var oxblood := Palette.colour("oxblood")
		_vignette_rect.color = Color(oxblood.r, oxblood.g, oxblood.b, _vignette * (0.14 + 0.16 * pulse))
	else:
		_vignette_rect.color = Color(0, 0, 0, 0)


func _apply_palette() -> void:
	_base_fill.color = Palette.colour("deep")
	_far_layer.modulate = Color.WHITE
	_water_layer.modulate = Color(1, 1, 1, 0.55)
	_mid_layer.modulate = Color(1, 1, 1, 0.35)
	_sand_layer.modulate = Color.WHITE
	_darken_rect.color = Color(Palette.colour("ink"), clampf(DARKEN_BASE + _depth * DARKEN_PER_DEPTH, 0.0, 0.7))


## A layer one texture tall, pinned to the top or the bottom edge, tiled across the width.
func _set_band(rect: TextureRect, tex: Texture2D, at_top: bool) -> void:
	rect.texture = tex
	rect.visible = tex != null
	var height := float(tex.get_height()) if tex != null else 0.0
	rect.anchor_left = 0.0
	rect.anchor_right = 1.0
	rect.offset_left = 0.0
	rect.offset_right = 0.0
	if at_top:
		rect.anchor_top = 0.0
		rect.anchor_bottom = 0.0
		rect.offset_top = 0.0
		rect.offset_bottom = height
		rect.grow_vertical = Control.GROW_DIRECTION_END
	else:
		rect.anchor_top = 1.0
		rect.anchor_bottom = 1.0
		rect.offset_top = -height
		rect.offset_bottom = 0.0
		rect.grow_vertical = Control.GROW_DIRECTION_BEGIN


## A layer that fills the screen and tiles in both axes; hidden without a texture.
func _set_full(rect: TextureRect, tex: Texture2D) -> void:
	rect.texture = tex
	rect.visible = tex != null


func _tile(rect: TextureRect) -> void:
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_TILE


func _spawn_bubbles() -> void:
	for i in BUBBLE_COUNT:
		var sprite := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_BUBBLES
		atlas.region = Rect2((i % 4) * 23, 0, 23, 40)
		sprite.texture = atlas
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.modulate = Color(0.6, 0.9, 1.0, 0.16)
		sprite.custom_minimum_size = Vector2(23, 40)
		sprite.size = Vector2(23, 40)
		sprite.stretch_mode = TextureRect.STRETCH_KEEP
		var on_left := i % 2 == 0
		var x := (40.0 + _noise(i * 13 + 3) * 320.0) if on_left else (910.0 + _noise(i * 17 + 7) * 320.0)
		var y := _noise(i * 29 + 11) * 720.0
		sprite.position = Vector2(x, y)
		_bubbles_root.add_child(sprite)
		_bubbles.append({
			"node": sprite,
			"x": x,
			"y": y,
			"speed": 14.0 + _noise(i * 7 + 1) * 18.0,
			"sway": 0.9 + _noise(i * 5 + 2) * 1.1,
			"phase": i * 1.3,
		})


## Deterministic 0..1 noise for placing scenery.
static func _noise(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)
