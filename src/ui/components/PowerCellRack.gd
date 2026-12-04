class_name PowerCellRack
extends Control

## The rack of Power Cells on the hull (ART_BIBLE 10). A cell is charged while the dive holds it;
## the ring marks the cells set to be spent on the next card. Press a cell to add one to the spend.

signal cell_pressed(spend: int)
signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden

const CHARGED := preload("res://assets/sprites/ui/ui_cell_charged_16x24.png")
const EMPTY := preload("res://assets/sprites/ui/ui_cell_empty_16x24.png")

@onready var cell_row: HBoxContainer = $Margin/Cells


func _ready() -> void:
	for index in cell_row.get_child_count():
		var cell := cell_row.get_child(index) as Button
		var spend := index + 1
		cell.pressed.connect(func() -> void: cell_pressed.emit(spend))
		cell.mouse_entered.connect(func() -> void: _hover(cell))
		cell.mouse_exited.connect(func() -> void: tip_hidden.emit())


func set_state(held: int, spending: int) -> void:
	for index in cell_row.get_child_count():
		var cell := cell_row.get_child(index) as Button
		var spend := index + 1
		cell.disabled = spend > held
		(cell.get_node("Icon") as TextureRect).texture = CHARGED if index < held else EMPTY
		cell.get_node("SelectRing").visible = index < spending


func _hover(cell: Button) -> void:
	var tip := DisplayNames.tip(&"term", "power_cell")
	tip_shown.emit(String(tip.get("title", "Power Cell")), String(tip.get("body", "")), cell.get_global_rect())
