class_name EdgePulse
extends RefCounted

## A subtle red pulse hugging the four edges of the playfield while oxygen is six or
## less. Pixel-hard bands (no gradients) that fade inwards; it sits beside the existing
## low-air vignette and banners, never replacing them.

const BAND_COUNT := 3
const BAND_WIDTH := 2.0
const RED := Color("#e11d2e")
const PEAK_ALPHA := 0.7
const RATE := 4.5


## Alpha of the outermost band at `time` for a pulse of `strength` (0 to 1).
static func alpha(strength: float, time: float) -> float:
	if strength <= 0.0:
		return 0.0
	return strength * PEAK_ALPHA * (0.45 + 0.55 * (0.5 + 0.5 * sin(time * RATE)))


## The rectangles of every band: `BAND_COUNT` rings of four strips, outermost first.
static func bands(field: Rect2) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for ring in BAND_COUNT:
		var inset := ring * BAND_WIDTH
		var box := field.grow(-inset)
		found.append(Rect2(box.position, Vector2(box.size.x, BAND_WIDTH)))
		found.append(Rect2(Vector2(box.position.x, box.end.y - BAND_WIDTH), Vector2(box.size.x, BAND_WIDTH)))
		found.append(Rect2(box.position + Vector2(0, BAND_WIDTH), Vector2(BAND_WIDTH, box.size.y - 2.0 * BAND_WIDTH)))
		found.append(Rect2(Vector2(box.end.x - BAND_WIDTH, box.position.y + BAND_WIDTH), Vector2(BAND_WIDTH, box.size.y - 2.0 * BAND_WIDTH)))
	return found


static func paint(ci: CanvasItem, field: Rect2, strength: float, time: float) -> void:
	var peak := alpha(strength, time)
	if peak <= 0.0:
		return
	var all := bands(field)
	for i in all.size():
		var ring := i / 4
		ci.draw_rect(all[i], Color(RED, peak * (1.0 - ring * 0.3)))
