class_name AbyssBackdrop
extends Control

## Full-bleed underwater backdrop built from repo `assets/` images (open water, reef
## silhouettes, seabed), darkened by a Darken layer so the bright tile path stays the
## focus. Reacts subtly to depth and the critical-oxygen vignette.

const DARKEN_BASE := 0.10
const DARKEN_PER_DEPTH := 0.015

const TEX_FAR := preload("res://assets/sprites/fantasy/Assets/PNG/layers/far.png")
const TEX_WATER := preload("res://assets/sprites/diving/PNG/environment/background.png")
const TEX_MID := preload("res://assets/sprites/diving/PNG/environment/midground.png")
const TEX_SAND := preload("res://assets/sprites/fantasy/Assets/PNG/layers/sand.png")
const TEX_BUBBLES := preload("res://assets/sprites/diving/PNG/FX/bubbles.png")

const BUBBLE_COUNT := 5

@onready var _base_fill: ColorRect = $BaseFill
@onready var _far_layer: TextureRect = $FarLayer
@onready var _water_layer: TextureRect = $WaterLayer
@onready var _mid_layer: TextureRect = $MidgroundLayer
@onready var _sand_layer: TextureRect = $SeabedLayer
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
	_far_layer.texture = TEX_FAR
	_water_layer.texture = TEX_WATER
	_mid_layer.texture = TEX_MID
	_sand_layer.texture = TEX_SAND
	_add_depth_gradient()
	_spawn_bubbles()
	_apply_palette()


## Swap in the textures a level authored for its backdrop layers; empty slots keep the
## default art.
func apply_level(data: LevelData) -> void:
	if data == null:
		return
	if data.far_layer != null:
		_far_layer.texture = data.far_layer
	if data.water_layer != null:
		_water_layer.texture = data.water_layer
	if data.midground_layer != null:
		_mid_layer.texture = data.midground_layer
	if data.seabed_layer != null:
		_sand_layer.texture = data.seabed_layer
	_clear_extra_layers()
	for layer in data.extra_layers:
		if layer != null and layer.texture != null:
			_add_extra_layer(layer)
	_apply_drift()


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
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	if layer.placement == BackdropLayer.Placement.BOTTOM:
		rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		rect.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		rect.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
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
		_vignette_rect.color = Color(0.75, 0.05, 0.08, _vignette * (0.14 + 0.16 * pulse))
	else:
		_vignette_rect.color = Color(0, 0, 0, 0)


func _apply_palette() -> void:
	_base_fill.color = DepthPalette.background(roundi(_depth)).darkened(0.4)
	var depth_fade := clampf(1.0 - _depth * 0.03, 0.6, 1.0)
	_far_layer.modulate = Color(0.62 * depth_fade, 0.85 * depth_fade, 1.0 * depth_fade, 1.0)
	_water_layer.modulate = Color(0.6, 0.85, 1.0, 0.10)
	_mid_layer.modulate = Color(0.45, 0.70, 0.85, 0.10)
	_sand_layer.modulate = Color(0.55, 0.75, 0.95, 0.80)
	_darken_rect.color = Color(0.01, 0.05, 0.12, clampf(DARKEN_BASE + _depth * DARKEN_PER_DEPTH, 0.0, 0.7))


## Soft surface light fading to a darker floor, so the flat water reads as depth.
func _add_depth_gradient() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.45, 0.80, 1.0, 0.26), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.02, 0.08, 0.38)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	var rect := TextureRect.new()
	rect.texture = tex
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	move_child(rect, _darken_rect.get_index() + 1)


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
		sprite.custom_minimum_size = Vector2(18, 32)
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var on_left := i % 2 == 0
		var x := (40.0 + UiKit.noise(i * 13 + 3) * 320.0) if on_left else (910.0 + UiKit.noise(i * 17 + 7) * 320.0)
		var y := UiKit.noise(i * 29 + 11) * 720.0
		sprite.position = Vector2(x, y)
		_bubbles_root.add_child(sprite)
		_bubbles.append({
			"node": sprite,
			"x": x,
			"y": y,
			"speed": 14.0 + UiKit.noise(i * 7 + 1) * 18.0,
			"sway": 0.9 + UiKit.noise(i * 5 + 2) * 1.1,
			"phase": i * 1.3,
		})
