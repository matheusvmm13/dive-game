class_name Cartridge
extends Button

## One cartridge on the belt (ART_BIBLE 7.1): brass frame, the 48 px card art in the window,
## the slot number on the plate (the strength it will play with), Power Cell pips and the
## Level II tag (Propellers I shows the carried weight it loses there instead). No name or
## effect text: the tooltip says those.

const FRAME_IDLE := preload("res://assets/sprites/ui/ui_cartridge_idle_80.png")
const FRAME_HOVER := preload("res://assets/sprites/ui/ui_cartridge_hover_80.png")
const FRAME_SELECTED := preload("res://assets/sprites/ui/ui_cartridge_selected_80.png")
const FRAME_DIM := preload("res://assets/sprites/ui/ui_cartridge_dim_80.png")

signal hover_started(cartridge: Cartridge)
signal hover_ended

@onready var frame: TextureRect = $Frame
@onready var tool_art: TextureRect = $ToolArt
@onready var slot_plate: Label = $SlotPlate
@onready var pips: HBoxContainer = $Pips
@onready var level_tag: Label = $LevelTag

var view: CardView = null
var slot: int = 0


func _ready() -> void:
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	_apply()


func set_view(model: CardView) -> void:
	view = model
	slot = model.slot
	if is_node_ready():
		_apply()


func is_selected() -> bool:
	return view != null and view.selected


func _apply() -> void:
	if view == null or view.card_id == "":
		return
	tool_art.texture = view.icon
	slot_plate.text = str(view.strength)
	_apply_tag()
	for index in pips.get_child_count():
		pips.get_child(index).visible = index < view.spent_cells
	pips.visible = view.spent_cells > 0
	_pick_frame()


## The small tag at the foot of the cartridge: the carried weight a Propellers I loses ("-2"),
## else the "II" of an upgraded card. A Level II Propellers has no weight, so they never meet.
func _apply_tag() -> void:
	if view.penalty > 0:
		level_tag.text = "-%d" % view.penalty
		level_tag.visible = true
	else:
		level_tag.text = "II"
		level_tag.visible = view.level >= RunState.LEVEL_II


func _pick_frame() -> void:
	if view == null:
		return
	var dim := not view.permitted
	if dim:
		frame.texture = FRAME_DIM
	elif view.selected:
		frame.texture = FRAME_SELECTED
	elif is_hovered():
		frame.texture = FRAME_HOVER
	else:
		frame.texture = FRAME_IDLE
	slot_plate.add_theme_color_override("font_color", Palette.colour("parchment") if dim else Palette.colour("ink"))
	tool_art.modulate = Color(1, 1, 1, 0.45) if dim else Color.WHITE


func _on_enter() -> void:
	_pick_frame()
	hover_started.emit(self)


func _on_exit() -> void:
	_pick_frame()
	hover_ended.emit()
