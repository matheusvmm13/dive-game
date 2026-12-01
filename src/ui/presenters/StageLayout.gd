class_name StageLayout
extends RefCounted

## Pure layout maths for the stage shell: where the centred 9:16 play column sits in the
## window. The column is the 270x480 canvas scaled uniformly, snapped to whole window
## pixels per canvas pixel when little is lost; everything outside it is backdrop.

const CANVAS := Vector2(270, 480)
## The scale snaps down to a whole number of window pixels per canvas pixel when that
## keeps at least this share of the exact fit.
const SNAP_KEEP := 0.85


class Layout:
	extends RefCounted
	## The whole window: the abyssal backdrop fills it.
	var backdrop: Rect2 = Rect2()
	## The centred 9:16 play column.
	var playfield: Rect2 = Rect2()
	var scale: float = 1.0


static func compute(window: Vector2) -> Layout:
	var layout := Layout.new()
	if window.x <= 0.0 or window.y <= 0.0:
		return layout
	layout.backdrop = Rect2(Vector2.ZERO, window)
	layout.scale = playfield_scale(window)
	var size := (CANVAS * layout.scale).round()
	var origin := ((window - size) / 2.0).round()
	layout.playfield = Rect2(origin, size)
	return layout


static func playfield_scale(window: Vector2) -> float:
	var fit := minf(window.x / CANVAS.x, window.y / CANVAS.y)
	var whole := floorf(fit)
	if whole >= 1.0 and whole / fit >= SNAP_KEEP:
		return whole
	return fit
