class_name BackpackSlot
extends Button

## One pocket of the satchel on the right wall (ART_BIBLE 10): the hidden-relic orb and its tier
## badge, `xN` when relics are stacked (Lost Loot). An empty pocket is a dark well.

signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden

var _bubble: HudModel.Bubble = null

@onready var relic: TextureRect = $Relic
@onready var badge: TextureRect = $Badge
@onready var count_label: Label = $CountLabel
@onready var select_ring: Panel = $SelectRing


func _ready() -> void:
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(_on_leave)
	clear()


func set_bubble(bubble: HudModel.Bubble) -> void:
	_bubble = bubble
	disabled = false
	relic.visible = true
	badge.visible = true
	badge.texture = TileView.ui_texture(TileView.BADGE_FILES[clampi(bubble.dots, 1, 5)])
	count_label.visible = bubble.count > 1
	count_label.text = "x%d" % bubble.count


func clear() -> void:
	_bubble = null
	disabled = true
	relic.visible = false
	badge.visible = false
	count_label.visible = false
	select_ring.visible = false


func _on_hover() -> void:
	if _bubble == null:
		return
	select_ring.visible = true
	var tip := DisplayNames.tip(&"term", "lost_loot" if _bubble.is_stack else "backpack")
	var body := "%s\nTier %s relic." % [tip.get("body", ""), TileBadges.roman(_bubble.dots)]
	tip_shown.emit(String(tip.get("title", "Backpack")), body, get_global_rect())


func _on_leave() -> void:
	select_ring.visible = false
	tip_hidden.emit()
