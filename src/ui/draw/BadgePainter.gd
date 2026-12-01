class_name BadgePainter
extends RefCounted

## Draws a TileBadges.Badge with the pixel atlas: a sand dune, branching coral, a vent
## cone with a rising puff, current chevrons, relic tiers I to V (pot, rune gem, rune
## tablet, chest, star idol) and the ruin-stack chest. TileBadges still decides which
## badge a tile gets; this only picks the sprite.

const TIER_OF_SHAPE := {
	TileBadges.Shape.CIRCLE: 1,
	TileBadges.Shape.DIAMOND: 2,
	TileBadges.Shape.TRIANGLE: 3,
	TileBadges.Shape.SQUARE: 4,
	TileBadges.Shape.STAR: 5,
}


static func paint(ci: CanvasItem, badge: TileBadges.Badge, centre: Vector2, time: float = 0.0) -> void:
	match badge.shape:
		TileBadges.Shape.DUNE:
			PixelAtlas.draw_sand(ci, centre)
		TileBadges.Shape.BRANCH:
			PixelAtlas.draw_coral(ci, centre)
		TileBadges.Shape.CONE:
			PixelAtlas.draw_vent(ci, centre)
			_puff(ci, centre, time)
		TileBadges.Shape.CHEVRON_DOWN, TileBadges.Shape.CHEVRON_UP:
			PixelAtlas.draw_current(ci, centre, badge.shape == TileBadges.Shape.CHEVRON_DOWN, badge.chevrons > 1)
		TileBadges.Shape.CHEST:
			PixelAtlas.draw_ruin(ci, centre)
		_:
			PixelAtlas.draw_relic(ci, centre, tier_of(badge.shape))


static func tier_of(shape: int) -> int:
	return TIER_OF_SHAPE.get(shape, 1)


## A single pixel of smoke climbing off the vent, so it reads as hot at a glance.
static func _puff(ci: CanvasItem, centre: Vector2, time: float) -> void:
	var rise := fposmod(time * 0.9, 1.0)
	var at := (centre + Vector2(roundf(sin(time * 5.0) * 1.0) - 1.0, -6.0 - roundf(rise * 3.0))).round()
	ci.draw_rect(Rect2(at, Vector2(2, 2)), Color(1, 0.95, 0.8, 1.0 - rise * 0.7))
