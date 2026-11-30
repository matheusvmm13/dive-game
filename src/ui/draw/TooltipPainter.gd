class_name TooltipPainter
extends RefCounted

## A hazard tooltip: a pulsing outline on the hazard's row and the explanation in a
## small panel under the trench.


static func paint(ci: CanvasItem, tooltip: HazardTooltips.Tooltip, first_row: int, time: float) -> void:
	if tooltip == null:
		return
	var pulse := 0.55 + 0.45 * sin(time * 6.0)
	var colour := UiKit.WARN if tooltip.kind == HazardTooltips.Kind.CORAL else UiKit.GOOD
	ci.draw_rect(UiMetrics.tile_rect(tooltip.row, first_row).grow(2), Color(colour, pulse), false, 2.0)
	UiKit.parchment(ci, UiMetrics.TOOLTIP)
	ci.draw_rect(Rect2(UiMetrics.TOOLTIP.position + Vector2(1, 1), Vector2(3, UiMetrics.TOOLTIP.size.y - 2)), colour.darkened(0.2))
	UiKit.paragraph(ci, UiMetrics.TOOLTIP.position + Vector2(9, 12), tooltip.text, 8, UiKit.PARCHMENT_INK, UiMetrics.TOOLTIP.size.x - 16.0)
