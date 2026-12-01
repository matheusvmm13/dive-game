class_name TooltipPainter
extends RefCounted

## A hazard tooltip: a pulsing outline on the hazard's row and the explanation in a
## small panel under the trench.


static func paint(ci: CanvasItem, tooltip: HazardTooltips.Tooltip, first_row: int, time: float) -> void:
	if tooltip == null:
		return
	var pulse := 0.55 + 0.45 * sin(time * 6.0)
	var colour := PackPalette.GOLD if tooltip.kind == HazardTooltips.Kind.CORAL else PackPalette.FOAM
	ci.draw_rect(UiMetrics.tile_rect(tooltip.row, first_row).grow(2), Color(colour, pulse), false, 2.0)
	ChromeKit.panel(ci, UiMetrics.TOOLTIP, colour)
	ci.draw_rect(Rect2(UiMetrics.TOOLTIP.position + Vector2(1, 1), Vector2(3, UiMetrics.TOOLTIP.size.y - 2)), colour)
	UiKit.paragraph(ci, UiMetrics.TOOLTIP.position + Vector2(9, 12), tooltip.text, 8, PackPalette.WHITE, UiMetrics.TOOLTIP.size.x - 16.0)
