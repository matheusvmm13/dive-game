class_name LedgerGauge
extends Control

## The ledger plaque (ART_BIBLE 10, GDD 7.2): a glass tube of gold (banked AP), a paler stretch for
## what the backpack is sure to add, a hatched stretch for what it could add, pace ticks per dive,
## one bell per dive and the figures ("3+2/?/27"). `QUOTA MET` is stamped when the quota is reached.

signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden

const MAX_TICKS := 6
const MAX_BELLS := 6
const BELL_STYLES := {
	LedgerModel.Pip.USED: &"BellUsed",
	LedgerModel.Pip.CURRENT: &"BellCurrent",
	LedgerModel.Pip.LEFT: &"BellLeft",
}

@onready var tube: Panel = $Tube
@onready var gold: ColorRect = $Tube/Gold
@onready var ghost_sure: ColorRect = $Tube/GhostSure
@onready var ghost: ColorRect = $Tube/Ghost
@onready var unknown: Label = $Tube/Unknown
@onready var pace_ticks: Control = $Tube/PaceTicks
@onready var figures: Label = $Figures
@onready var dive_bells: HBoxContainer = $DiveBells
@onready var stamp: Label = $Stamp

var _model: LedgerModel = null


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		var tip := DisplayNames.tip(&"term", "ap")
		tip_shown.emit(String(tip.get("title", "Archive Points")), String(tip.get("body", "")), get_global_rect()))
	mouse_exited.connect(func() -> void: tip_hidden.emit())
	if _model != null:
		_apply()


func set_model(model: LedgerModel) -> void:
	_model = model
	if is_node_ready():
		_apply()


func _inner_width() -> float:
	return gold.get_parent().size.x - 2.0 * gold.position.x


func _apply() -> void:
	var width := _inner_width()
	var height := gold.size.y
	var banked_x := width * _model.gold_share()
	var sure_x := maxf(width * _model.min_share(), banked_x)
	var top_x := maxf(width * _model.ghost_share(), sure_x)
	gold.size = Vector2(banked_x, height)
	ghost_sure.position.x = gold.position.x + banked_x
	ghost_sure.size = Vector2(sure_x - banked_x, height)
	ghost.position.x = gold.position.x + sure_x
	ghost.size = Vector2(top_x - sure_x, height)
	(ghost.material as ShaderMaterial).set_shader_parameter("area_size", ghost.size)
	unknown.visible = _model.ghost_is_range
	unknown.position.x = gold.position.x + (sure_x + top_x) * 0.5 - unknown.size.x * 0.5
	for index in pace_ticks.get_child_count():
		var tick := pace_ticks.get_child(index) as ColorRect
		tick.visible = index < _model.pace_ticks.size()
		if tick.visible:
			tick.position.x = gold.position.x + width * clampf(float(_model.pace_ticks[index]) / maxf(_model.quota, 1.0), 0.0, 1.0)
	figures.text = _model.label
	for index in dive_bells.get_child_count():
		var bell := dive_bells.get_child(index) as Control
		bell.visible = index < _model.pips.size()
		if bell.visible:
			bell.theme_type_variation = BELL_STYLES.get(_model.pips[index], &"BellLeft")
	stamp.modulate.a = _model.stamp_alpha()
	stamp.visible = _model.stamp_alpha() > 0.0
	tube.self_modulate = Color.WHITE.lerp(Color(2.0, 2.0, 2.0), clampf(_model.snap_flash, 0.0, 1.0) * 0.5)
