class_name RewardArt
extends RefCounted

## Small drawn icons for the Salvage Press melt tray options: a gadget is a bolt in a
## box, an air tank or a Power Cell slot are suit boosts, an upgrade is a card with an up
## arrow, a module is a chip.


static func paint(ci: CanvasItem, reward: RewardCard, centre: Vector2, time: float) -> void:
	match reward.kind:
		RewardCard.Kind.GADGET:
			_box(ci, centre, UiKit.ACTIVE_FILL)
			UiKit.bolt(ci, centre, 8.0, UiKit.GOLD)
		RewardCard.Kind.SUIT_O2:
			ci.draw_rect(Rect2(centre.x - 6, centre.y - 8, 12, 17), UiKit.GOOD)
			ci.draw_rect(Rect2(centre.x - 3, centre.y - 12, 6, 4), UiKit.GOOD.darkened(0.4))
			ci.draw_circle(centre + Vector2(8, -9 - fposmod(time, 1.0) * 4.0), 1.5, Color(1, 1, 1, 0.8))
		RewardCard.Kind.SUIT_POWER_CELL:
			_box(ci, centre, Color("#3B2A00"))
			ci.draw_rect(Rect2(centre.x - 7, centre.y - 5, 14, 10), UiKit.GOLD)
			ci.draw_rect(Rect2(centre.x + 7, centre.y - 2, 2, 4), UiKit.GOLD)
		RewardCard.Kind.UPGRADE:
			_box(ci, centre, Color("#14532D"))
			var rise := sin(time * 4.0) * 1.5
			ci.draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -8 + rise), centre + Vector2(7, 1 + rise), centre + Vector2(3, 1 + rise), centre + Vector2(3, 8), centre + Vector2(-3, 8), centre + Vector2(-3, 1 + rise), centre + Vector2(-7, 1 + rise)]), UiKit.GOOD)
		RewardCard.Kind.MODULE:
			_box(ci, centre, Color("#4C1D95").lerp(Color("#1E3A8A"), 0.5))
			ci.draw_rect(Rect2(centre.x - 5, centre.y - 5, 10, 10), UiKit.INK)
			for i in 3:
				ci.draw_rect(Rect2(centre.x - 7, centre.y - 4 + i * 4, 2, 2), UiKit.INK)
				ci.draw_rect(Rect2(centre.x + 5, centre.y - 4 + i * 4, 2, 2), UiKit.INK)


static func _box(ci: CanvasItem, centre: Vector2, fill: Color) -> void:
	UiKit.bevel(ci, Rect2(centre - Vector2(13, 13), Vector2(26, 26)), fill)
