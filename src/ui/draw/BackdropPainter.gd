class_name BackdropPainter
extends RefCounted

## The full-window background behind the play column: flat, dark and quiet, the darkest
## pack blue (Downwell's black sides). Nothing moves out here so the eye stays on the well.


static func paint(ci: CanvasItem, window: Rect2) -> void:
	ci.draw_rect(window, PackPalette.ABYSS)
