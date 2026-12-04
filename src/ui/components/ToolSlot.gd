class_name ToolSlot
extends Button

## One tool of the hand (ART_BIBLE 9): its 48 px art in a dark well; a gold ring marks the tool
## that is armed. The name and the effect are in the tooltip, never on the slot.

signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden

var tool_id: String = ""

@onready var icon_rect: TextureRect = $Icon
@onready var name_label: Label = $NameLabel
@onready var empty_label: Label = $EmptyLabel
@onready var select_ring: Panel = $SelectRing


func _ready() -> void:
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(func() -> void: tip_hidden.emit())
	clear()


func set_tool(id: String, armed: bool) -> void:
	tool_id = id
	disabled = false
	var path := "res://assets/sprites/tools/tool_%s_48.png" % id
	icon_rect.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	icon_rect.visible = true
	name_label.text = DisplayNames.tool(id)
	empty_label.visible = false
	select_ring.visible = armed


func clear() -> void:
	tool_id = ""
	disabled = true
	icon_rect.visible = false
	name_label.text = ""
	empty_label.visible = false
	select_ring.visible = false


func _on_hover() -> void:
	if tool_id == "":
		return
	var tip := DisplayNames.tip(&"tool", tool_id)
	tip_shown.emit(String(tip.get("title", "")), String(tip.get("body", "")), get_global_rect())
