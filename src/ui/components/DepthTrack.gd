class_name DepthTrack
extends Control

## Depth as painted marks down the wall (ART_BIBLE 10): a gem rides the marks as the diver sinks.
## The figure under the marks is the current depth.

signal tip_shown(title: String, body: String, anchor: Rect2)
signal tip_hidden

var _depth: int = 0
var _length: int = 1

@onready var track: TextureRect = $Track
@onready var marker: TextureRect = $Marker
@onready var value_label: Label = $ValueLabel


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		var tip := DisplayNames.tip(&"term", "depth")
		tip_shown.emit(String(tip.get("title", "Depth")), "%s\nTile %d of %d." % [tip.get("body", ""), _depth, _length], get_global_rect()))
	mouse_exited.connect(func() -> void: tip_hidden.emit())
	_apply()


func set_state(depth: int, length: int) -> void:
	_depth = depth
	_length = maxi(length, 1)
	if is_node_ready():
		_apply()


func _apply() -> void:
	var travel := track.size.y - marker.size.y
	var share := clampf(float(_depth) / _length, 0.0, 1.0)
	marker.position.y = track.position.y + travel * share
	value_label.text = "%d" % _depth
