class_name AbyssBackdrop
extends Control

## Full-bleed underwater backdrop built from repo `assets/` images (open water, reef
## silhouettes, seabed), darkened by a Darken layer so the bright tile path stays the
## focus. Reacts subtly to depth and the critical-oxygen vignette.

const DARKEN_BASE := 0.52
const DARKEN_PER_DEPTH := 0.03

const TEX_FAR := preload("res://assets/sprites/fantasy/Assets/PNG/layers/far.png")
const TEX_WATER := preload("res://assets/sprites/diving/PNG/environment/background.png")
const TEX_MID := preload("res://assets/sprites/diving/PNG/environment/midground.png")
const TEX_SAND := preload("res://assets/sprites/fantasy/Assets/PNG/layers/sand.png")
const TEX_BUBBLES := preload("res://assets/sprites/diving/PNG/FX/bubbles.png")

const BUBBLE_COUNT := 10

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_far_layer.texture = TEX_FAR
	_water_layer.texture = TEX_WATER
	_mid_layer.texture = TEX_MID
	_sand_layer.texture = TEX_SAND
	_spawn_bubbles()
	_apply_palette()


func set_depth_and_alert(depth_row: float, oxygen_vignette: float) -> void:
	_depth = maxf(depth_row, 0.0)
	_vignette = clampf(oxygen_vignette, 0.0, 1.0)
	if is_node_ready():
		_apply_palette()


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
	_base_fill.color = DepthPalette.background(roundi(_depth)).darkened(0.62)
	var depth_fade := clampf(1.0 - _depth * 0.05, 0.5, 1.0)
	_far_layer.modulate = Color(0.78 * depth_fade, 0.88 * depth_fade, 1.0 * depth_fade, 1.0)
	_water_layer.modulate = Color(0.55, 0.75, 0.95, 0.22)
	_mid_layer.modulate = Color(0.55, 0.78, 0.85, 0.55)
	_sand_layer.modulate = Color(0.75, 0.85, 1.0, 0.85)
	_darken_rect.color = Color(0.01, 0.04, 0.09, clampf(DARKEN_BASE + _depth * DARKEN_PER_DEPTH, 0.0, 0.8))


func _spawn_bubbles() -> void:
	for i in BUBBLE_COUNT:
		var sprite := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_BUBBLES
		atlas.region = Rect2((i % 4) * 23, 0, 23, 40)
		sprite.texture = atlas
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.modulate = Color(0.55, 0.85, 1.0, 0.22)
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
