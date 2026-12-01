class_name ChromeGlyph
extends Control

## A non-interactive glyph that heads a chrome row (the pack sack, the battery bolt).

enum Kind { PACK, BOLT }

@export var kind: Kind = Kind.PACK
var tint: Color = UiKit.DIM


func _init() -> void:
	custom_minimum_size = Vector2(22, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size * 0.5
	match kind:
		Kind.PACK:
			ChromeStyle.pack(self, c, tint)
		Kind.BOLT:
			UiKit.bolt(self, c, 8.0, UiKit.GOLD)
