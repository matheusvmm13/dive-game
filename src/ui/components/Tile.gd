class_name Tile
extends Control

## One ledge of the trench (ART_BIBLE 4 and 6). Shows the sprite, its signal lip, the
## numeral, pips, badge and caption. `PlayColumn` places it and sets its zoom.

enum Lit { NONE, SAFE, DANGER, FATAL }

const SPRITE_PX := 64
const SHADOW_OFFSET := Vector2(6, 10)
const FRAME_SECONDS := 0.4
const SCAN_SECONDS := 0.5
const LIP_FATAL := preload("res://assets/sprites/ui/ui_lip_fatal_8.png")
const GLYPH_X := preload("res://assets/sprites/glyphs/glyph_x_16.png")

@onready var shadow: TextureRect = $Shadow
@onready var ledge: TextureRect = $Ledge
@onready var glyph: TextureRect = $Glyph
@onready var lip_glow: ColorRect = $LipGlow
@onready var lip: ColorRect = $Lip
@onready var lip_stripes: TextureRect = $LipStripes
@onready var relic: RelicTile = $Relic
@onready var numeral: Label = $Numeral
@onready var pips: HBoxContainer = $Pips
@onready var flash: ColorRect = $Flash
@onready var caption: Label = $Caption
@onready var ring: Panel = $Ring

var view: TileView = null
var lit: int = Lit.NONE
var animate: bool = true
var _frame: int = 0
var _clock: float = 0.0
var _lip_px: float = 2.0


func _ready() -> void:
	lip_stripes.texture = LIP_FATAL
	glyph.texture = GLYPH_X
	_apply()


func set_model(model: TileView) -> void:
	view = model
	_frame = 0
	if is_node_ready():
		_apply()


func set_lit(level: int, focused: bool = false) -> void:
	lit = level
	if is_node_ready():
		_apply_lit()
		ring.visible = focused


func set_zoom(zoom: float) -> void:
	scale = Vector2(zoom, zoom)
	_lip_px = maxf(2.0, 2.0 / zoom)
	if is_node_ready() and view != null:
		_place_lip()
		_place_glyph()


## Where the diver's feet land, in this node's parent space.
func stand_in_parent() -> Vector2:
	var stand := Vector2(view.stand) if view != null else Vector2(32, 20)
	return position + stand * scale.x


func screen_rect() -> Rect2:
	return Rect2(position, Vector2(SPRITE_PX, SPRITE_PX) * scale.x)


## Scan stage 2: the orb flares for 2 frames of `parchment`, then shows its badge.
func play_flare() -> void:
	_flash(Palette.colour("parchment"))


## Scan stage 3: an orb inside a Silt Cloud flickers 2 frames of `sage` and stays hidden.
func play_blocked() -> void:
	_flash(Palette.colour("sage"))


## A tile the scan just revealed: the badge waits for the ring, the orb flares, the badge shows.
func play_reveal(delay: float) -> void:
	_show_badge(false)
	var tween := create_tween()
	tween.tween_interval(delay if MotionSetting.enabled else 0.0)
	tween.tween_callback(play_flare)
	tween.tween_interval(0.15 if MotionSetting.enabled else 0.05)
	tween.tween_callback(func() -> void: _show_badge(view != null and view.badge != null))


func _show_badge(on: bool) -> void:
	relic.visible = on
	numeral.visible = on
	pips.visible = on and view != null and view.pips > 0


func _flash(colour: Color) -> void:
	flash.color = colour
	flash.visible = true
	var tween := create_tween()
	tween.tween_interval(0.15 if MotionSetting.enabled else 0.05)
	tween.tween_callback(func() -> void: flash.visible = false)


func _process(delta: float) -> void:
	if view == null or view.frames.size() < 2 or not animate or not MotionSetting.enabled:
		return
	_clock += delta
	if _clock >= FRAME_SECONDS:
		_clock = 0.0
		_frame = (_frame + 1) % view.frames.size()
		ledge.texture = view.frames[_frame]
		shadow.texture = view.frames[_frame]


func _apply() -> void:
	if view == null:
		visible = false
		return
	visible = true
	ledge.texture = view.sprite
	shadow.texture = view.sprite
	shadow.position = SHADOW_OFFSET
	relic.set_model(view)
	numeral.text = view.numeral
	for index in pips.get_child_count():
		pips.get_child(index).visible = index < view.pips
	_show_badge(relic.visible)
	caption.text = view.caption
	caption.visible = view.caption != ""
	_place_lip()
	_place_glyph()
	_apply_lit()


func _place_glyph() -> void:
	var inverse := 1.0 / maxf(scale.x, 0.01)
	glyph.scale = Vector2(inverse, inverse)
	glyph.position = Vector2(view.lip.position) + Vector2(view.lip.size.x / 2.0 - 8.0 * inverse, -16.0 * inverse)


func _place_lip() -> void:
	lip.position = Vector2(view.lip.position)
	lip.size = Vector2(view.lip.size.x, _lip_px)
	lip_glow.position = lip.position - Vector2(0, _lip_px * 1.5)
	lip_glow.size = Vector2(lip.size.x, _lip_px * 1.5)
	lip_stripes.position = lip.position - Vector2(0, _lip_px * 0.5)
	lip_stripes.size = Vector2(lip.size.x, _lip_px * 1.5)


func _apply_lit() -> void:
	var safe := lit == Lit.SAFE
	var danger := lit == Lit.DANGER
	var fatal := lit == Lit.FATAL
	lip.visible = safe or danger
	lip_glow.visible = safe or danger
	lip_stripes.visible = fatal
	glyph.visible = fatal
	var tint := Palette.colour("current") if safe else Palette.colour("amber")
	lip.color = tint
	lip_glow.color = Color(tint, 0.5)
