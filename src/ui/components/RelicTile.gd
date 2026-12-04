class_name RelicTile
extends Control

## The tier badge on the orb of a revealed relic (ART_BIBLE 6.1): the tier shape in the tier
## colour. `Tile` draws the numeral and the pips over it. `Sprite`, `PointsLabel` and
## `NewTag` serve the Codex and the Archive cards of M5 slice S5-06.

@onready var sprite: TextureRect = $Sprite
@onready var tier_badge: TextureRect = $TierBadge
@onready var points_label: Label = $PointsLabel
@onready var new_tag: Label = $NewTag


func set_model(view: TileView) -> void:
	visible = view != null and view.badge != null
	if not visible:
		return
	tier_badge.texture = view.badge
