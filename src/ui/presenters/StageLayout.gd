class_name StageLayout
extends RefCounted

## Pure layout maths for the stage shell: where the centred 9:16 playfield sits in the
## window and whether the desktop companion panels fit beside it. The playfield is the
## 270x480 canvas scaled uniformly; panels only ever use leftover width.

const CANVAS := Vector2(270, 480)
## Narrowest a companion panel may be, in window pixels. Companions show only when
## BOTH panels fit (`window.x >= playfield width + 2 * PANEL_MIN`).
const PANEL_MIN := 160.0
## Widest a panel grows; extra width stays deep-sea frame.
const PANEL_MAX := 300.0
## The scale snaps down to a whole number of window pixels per canvas pixel when that
## keeps at least this share of the exact fit.
const SNAP_KEEP := 0.85


class Layout:
	extends RefCounted
	var playfield: Rect2 = Rect2()
	var left: Rect2 = Rect2()
	var right: Rect2 = Rect2()
	var scale: float = 1.0
	var show_companions: bool = false

	## A panel's size in its own logical pixels (panels draw at the playfield's scale).
	func panel_logical_size(panel: Rect2) -> Vector2:
		return panel.size / scale if scale > 0.0 else Vector2.ZERO


static func compute(window: Vector2) -> Layout:
	var layout := Layout.new()
	if window.x <= 0.0 or window.y <= 0.0:
		return layout
	layout.scale = playfield_scale(window)
	var size := (CANVAS * layout.scale).round()
	var origin := ((window - size) / 2.0).round()
	layout.playfield = Rect2(origin, size)
	var leftover := window.x - size.x
	if leftover >= 2.0 * PANEL_MIN:
		var panel := minf(floorf(leftover / 2.0), PANEL_MAX)
		layout.show_companions = true
		layout.left = Rect2(origin.x - panel, origin.y, panel, size.y)
		layout.right = Rect2(origin.x + size.x, origin.y, panel, size.y)
	return layout


static func playfield_scale(window: Vector2) -> float:
	var fit := minf(window.x / CANVAS.x, window.y / CANVAS.y)
	var whole := floorf(fit)
	if whole >= 1.0 and whole / fit >= SNAP_KEEP:
		return whole
	return fit
