class_name QuotaBar
extends RefCounted

## The Research Point gauge on the intermission, workbench and result screens: banked
## points in gold, the points a pending Bank would add in a lighter band, and the
## figures in the sans number face on a glass tag.


static func paint(ci: CanvasItem, rect: Rect2, current: int, pending: int, quota: int, tone: Color = UiKit.GOLD) -> void:
	UiKit.brass_frame(ci, rect)
	var inner := rect.grow(-3)
	var share := func(points: int) -> float: return clampf(float(points) / maxf(quota, 1.0), 0.0, 1.0)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * share.call(current + pending), inner.size.y)), Color(tone, 0.45))
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * share.call(current), inner.size.y)), tone)
	var figure := "%d/%d" % [current, quota] if pending <= 0 else "%d+%d/%d" % [current, pending, quota]
	var tag := UiKit.text_width("RP", 8) + 3.0
	var plate := Rect2(inner.position, Vector2(tag + UiKit.number_width(figure, 10) + 7, inner.size.y))
	ci.draw_rect(plate, Color(UiKit.GLASS, 0.88))
	UiKit.text(ci, plate.position + Vector2(2, 8), "RP", 8, UiKit.DIM)
	UiKit.number(ci, plate.position + Vector2(2 + tag, 8), figure, 10, UiKit.INK)
