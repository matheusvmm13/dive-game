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
	UiKit.box(ci, UiMetrics.TOOLTIP, Color("#0B1220"), colour)
	UiKit.paragraph(ci, UiMetrics.TOOLTIP.position + Vector2(6, 12), tooltip.text, 8, UiKit.INK, UiMetrics.TOOLTIP.size.x - 12.0)
