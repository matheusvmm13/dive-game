class_name LegendPanel
extends Control

## The key of the dive screen: one row per icon, the real icon and one short line. Opens on
## the `legend` action (L) and closes on the same key, Escape or the Close button. The lines live
## in `DisplayNames.legend_line`.

signal closed

const ROWS: Array[StringName] = [&"Air", &"Drain", &"Depth", &"Quota", &"Cartridge", &"PowerCell", &"Tier", &"Fork", &"Hatch", &"Fatal"]

@onready var _close: Button = $Plate/Box/CloseButton


func _ready() -> void:
	for row in ROWS:
		get_node("Plate/Box/Rows/%s" % row).find_child("Text", false, false).text = DisplayNames.legend_line(row)
	_close.pressed.connect(close)


func open() -> void:
	visible = true
	_close.grab_focus()


func close() -> void:
	if visible:
		visible = false
		closed.emit()
