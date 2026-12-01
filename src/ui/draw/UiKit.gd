class_name UiKit
extends RefCounted

## Small drawing helpers shared by every painter: brass chrome, wells, text. The
## sprites (diver, sub, relics, terrain) live in PixelAtlas.

## The weathered brass and parchment palette. Text on dark brass and glass is cream
## (INK); text on parchment and light brass is PARCHMENT_INK. TEXT_PAIRS lists every
## pairing the UI draws so a test can hold them all to WCAG AA (4.5:1).
const INK := Color("#FFF4D0")
const DIM := Color("#CDB98A")
const PANEL := Color("#2B1D0C")
const PANEL_EDGE := Color("#6E4E1C")
const GOOD := Color("#4FE0C0")
const WARN := Color("#FFC53D")
const BAD := Color("#FF6B5E")
const GOLD := Color("#FFD34D")

const BRASS_LIGHT := Color("#E2C36B")
const BRASS := Color("#B58B3A")
const BRASS_DARK := Color("#6E4E1C")
const BRASS_SHADOW := Color("#3A2810")
const VERDIGRIS := Color("#3F8F7B")
const PARCHMENT := Color("#E8D8AC")
const PARCHMENT_DARK := Color("#C8B07A")
const PARCHMENT_STAIN := Color("#B89A5E")
const PARCHMENT_INK := Color("#2A1A0B")
const GLASS := Color("#08121C")

## [text colour, background colour, what it is] for every pairing the UI draws.
const TEXT_PAIRS := [
	[INK, BRASS_SHADOW, "cream on the brass plate"],
	[INK, GLASS, "cream on the gauge glass"],
	[INK, BRASS_DARK, "cream on dark brass"],
	[DIM, BRASS_SHADOW, "muted label on the brass plate"],
	[GOLD, GLASS, "gold numbers on the gauge glass"],
	[GOOD, GLASS, "good (teal) on glass"],
	[WARN, GLASS, "warning (amber) on glass"],
	[BAD, GLASS, "danger (red) on glass"],
	[WARN, BRASS_SHADOW, "warning on the brass plate"],
	[PARCHMENT_INK, PARCHMENT, "ink on parchment"],
	[PARCHMENT_INK, PARCHMENT_DARK, "ink on shaded parchment"],
	[PARCHMENT_INK, BRASS_LIGHT, "ink on polished brass"],
	[PARCHMENT_INK, BRASS, "ink on brass"],
	[INK, ACTIVE_FILL, "cream on an active (green) button"],
	[DIM, GLASS, "muted label on glass"],
	[INK, PANEL, "cream on the dialog panel"],
	[DIM, PANEL, "muted label on the dialog panel"],
]

const ACTIVE_FILL := Color("#1F5A4A")

const DOT_COLOURS := {
	1: PackPalette.FOAM,
	2: PackPalette.GOLD,
	3: PackPalette.EMBER,
	4: PackPalette.CORAL,
	5: PackPalette.DANGER,
}

const CARD_COLOURS := {
	ConveyorState.ID_TOW: Color("#B45309"),
	ConveyorState.ID_REBREATHER: Color("#0F766E"),
	ConveyorState.ID_SALVAGE: Color("#15803D"),
	ConveyorState.ID_SONAR: Color("#6D28D9"),
	ConveyorState.ID_PROPELLERS: Color("#A16207"),
}


## WCAG contrast ratio of two colours (1 to 21).
static func contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().r * 0.2126 + a.srgb_to_linear().g * 0.7152 + a.srgb_to_linear().b * 0.0722
	var lb := b.srgb_to_linear().r * 0.2126 + b.srgb_to_linear().g * 0.7152 + b.srgb_to_linear().b * 0.0722
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Type tiers. The fonts are pixel fonts designed on an 8 px grid, so text is drawn
## at exactly 8 or 16 px with no smoothing: crisp at the 4x integer scale.
const SMALL := 8
const MEDIUM := 16
const LARGE := 17
const LINE_HEIGHT := 10

const FONT_BODY := "res://assets/fonts/Silkscreen-Regular.ttf"
const FONT_BOLD := "res://assets/fonts/Silkscreen-Bold.ttf"
const FONT_TITLE := "res://assets/fonts/PressStart2P-Regular.ttf"

const FONT_NUMBERS := "res://assets/fonts/AtkinsonHyperlegible-Bold.ttf"

static var _fonts: Dictionary = {}
static var _numbers: Font = null


## The sans-serif face for numbers (Atkinson Hyperlegible Bold, built for legibility).
static func number_font() -> Font:
	if _numbers == null:
		var loaded: FontFile = load(FONT_NUMBERS)
		loaded.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		loaded.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		loaded.hinting = TextServer.HINTING_NORMAL
		var tabular := FontVariation.new()
		tabular.base_font = loaded
		tabular.opentype_features = {"tnum": 1}
		_numbers = tabular
	return _numbers


## A figure with a one-pixel dark outline, so it stays readable over any fill behind it.
static func number_outlined(ci: CanvasItem, pos: Vector2, label: String, size: int, colour: Color, outline: Color) -> void:
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		number(ci, pos + offset, label, size, outline)
	number(ci, pos, label, size, colour)


static func number_width(label: String, size: int) -> float:
	return number_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A number or short figure in the sans-serif face; `pos.y` is the baseline.
static func number(ci: CanvasItem, pos: Vector2, label: String, size: int, colour: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	ci.draw_string(number_font(), pos.round(), label, align, width, size, colour)


## A number centred inside a rectangle.
static func number_in(ci: CanvasItem, rect: Rect2, label: String, size: int, colour: Color) -> void:
	var baseline := rect.position.y + rect.size.y / 2.0 + size * 0.36
	ci.draw_string(number_font(), Vector2(rect.position.x, baseline).round(), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, colour)


## Legacy sizes (7-12 px scattered through the painters) snap to the 8 or 16 px grid.
static func snap_size(size: int) -> int:
	return SMALL if size <= 10 else MEDIUM


static func font_for(tier: int) -> Font:
	if not _fonts.has(tier):
		var path := FONT_BODY
		if tier == MEDIUM:
			path = FONT_BOLD
		elif tier == LARGE:
			path = FONT_TITLE
		var loaded: FontFile = load(path)
		loaded.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		loaded.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		loaded.hinting = TextServer.HINTING_NONE
		_fonts[tier] = loaded
	return _fonts[tier]


## The font for a pixel size; LARGE (17) picks the title face drawn at 16.
static func font(size: int = SMALL) -> Font:
	return font_for(LARGE if size >= LARGE else (MEDIUM if size > 10 else SMALL))


static func _px(size: int) -> int:
	return MEDIUM if size >= LARGE else snap_size(size)


static func line_height(size: int) -> int:
	return LINE_HEIGHT if _px(size) == SMALL else LINE_HEIGHT * 2


static func text(ci: CanvasItem, pos: Vector2, label: String, size: int, colour: Color, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	ci.draw_string(font(size), pos.round(), label, align, width, _px(size), colour)


## Word-wrapped text whose first line sits on `pos.y`.
static func paragraph(ci: CanvasItem, pos: Vector2, label: String, size: int, colour: Color, width: float) -> void:
	var y := pos.y
	for line in wrap_lines(label, size, width):
		ci.draw_string(font(size), Vector2(pos.x, y).round(), line, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(size), colour)
		y += line_height(size)


## Greedy word wrap by the width the font really gives each line.
static func wrap_lines(label: String, size: int, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var current := ""
	for word in label.split(" ", false):
		var trial := word if current == "" else current + " " + word
		if current != "" and text_width(trial, size) > width:
			lines.append(current)
			current = word
		else:
			current = trial
	if current != "":
		lines.append(current)
	return lines


## Text centred inside a rectangle.
static func text_in(ci: CanvasItem, rect: Rect2, label: String, size: int, colour: Color) -> void:
	var px := _px(size)
	var baseline := rect.position.y + rect.size.y / 2.0 + px * 0.375
	ci.draw_string(font(size), Vector2(rect.position.x, baseline).round(), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, px, colour)


static func box(ci: CanvasItem, rect: Rect2, fill: Color, border: Color = Color(0, 0, 0, 0)) -> void:
	ci.draw_rect(rect, fill)
	if border.a > 0.0:
		ci.draw_rect(rect, border, false, 1.0)


static func button(ci: CanvasItem, rect: Rect2, label: String, enabled: bool = true, active: bool = false, size: int = 9) -> void:
	_button_face(ci, rect, enabled, active)
	text_in(ci, rect, label, size, _button_ink(enabled, active))


static func _button_face(ci: CanvasItem, rect: Rect2, enabled: bool, active: bool) -> void:
	var fill := BRASS if enabled else BRASS_SHADOW
	if active:
		fill = ACTIVE_FILL
	bevel(ci, rect, fill, Color(1, 1, 1, 0.32) if enabled else Color(1, 1, 1, 0.08), Color(0, 0, 0, 0.45))
	ci.draw_rect(rect, GOOD if active else (BRASS_DARK if enabled else BRASS_DARK.darkened(0.3)), false, 1.0)


static func _button_ink(enabled: bool, active: bool) -> Color:
	if active:
		return INK
	return PARCHMENT_INK if enabled else DIM


## A weathered brass bezel round a glass inset. Used for gauges and wells.
static func brass_frame(ci: CanvasItem, rect: Rect2, fill: Color = GLASS) -> void:
	ci.draw_rect(rect, BRASS_SHADOW)
	var bezel := rect.grow(-1)
	ci.draw_rect(bezel, BRASS)
	ci.draw_rect(Rect2(bezel.position, Vector2(bezel.size.x, 1)), BRASS_LIGHT)
	ci.draw_rect(Rect2(bezel.position, Vector2(1, bezel.size.y)), BRASS_LIGHT)
	ci.draw_rect(Rect2(bezel.position.x, bezel.end.y - 1, bezel.size.x, 1), BRASS_DARK)
	ci.draw_rect(Rect2(bezel.end.x - 1, bezel.position.y, 1, bezel.size.y), BRASS_DARK)
	ci.draw_rect(rect.grow(-3), fill)
	_patina(ci, rect)


## A slim brass tube: dark outline, a bright-topped brass bezel, glass inside. Returns
## the glass rectangle to draw the fill in.
static func tube_frame(ci: CanvasItem, rect: Rect2, fill: Color = GLASS) -> Rect2:
	ci.draw_rect(rect, BRASS_SHADOW)
	var bezel := rect.grow(-1)
	ci.draw_rect(bezel, BRASS)
	ci.draw_rect(Rect2(bezel.position, Vector2(bezel.size.x, 1)), BRASS_LIGHT)
	ci.draw_rect(Rect2(bezel.position.x, bezel.end.y - 1, bezel.size.x, 1), BRASS_DARK)
	var inner := rect.grow(-2)
	ci.draw_rect(inner, fill)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), Color(1, 1, 1, 0.1))
	return inner


## A thin brass-rimmed glass recess for small slots (backpack, batteries, gadgets).
static func well(ci: CanvasItem, rect: Rect2, fill: Color = GLASS) -> void:
	ci.draw_rect(rect, BRASS_DARK)
	ci.draw_rect(rect.grow(-1), fill)
	ci.draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, 1), Color(0, 0, 0, 0.5))
	ci.draw_rect(Rect2(rect.position.x + 1, rect.end.y - 1, rect.size.x - 2, 1), BRASS.darkened(0.1))


## A full-width brass plate (HUD, tray, conveyor): dark brass with a bright rim on the
## edge that faces the trench and a rivet at each end.
static func plate(ci: CanvasItem, rect: Rect2, rim_below: bool = true) -> void:
	ci.draw_rect(rect, BRASS_SHADOW)
	var edge_y := rect.end.y - 3.0 if rim_below else rect.position.y
	ci.draw_rect(Rect2(rect.position.x, edge_y, rect.size.x, 3), BRASS)
	ci.draw_rect(Rect2(rect.position.x, edge_y if rim_below else edge_y + 2, rect.size.x, 1), BRASS_LIGHT if rim_below else BRASS_DARK)
	ci.draw_rect(Rect2(rect.position.x, edge_y + (2 if rim_below else 0), rect.size.x, 1), BRASS_DARK if rim_below else BRASS_LIGHT)
	var y := edge_y + 1.5
	rivet(ci, Vector2(rect.position.x + 3, y))
	rivet(ci, Vector2(rect.end.x - 3, y))
	_patina(ci, Rect2(rect.position.x, edge_y, rect.size.x, 3))


static func rivet(ci: CanvasItem, centre: Vector2) -> void:
	ci.draw_rect(Rect2(centre - Vector2(1, 1), Vector2(2, 2)), BRASS_LIGHT)
	ci.draw_rect(Rect2(centre + Vector2(0, 0), Vector2(1, 1)), BRASS_SHADOW)


## A parchment card or label: aged paper with stained speckles, a shaded foot and a
## thin brass rim. Ink on it is PARCHMENT_INK.
static func parchment(ci: CanvasItem, rect: Rect2, rim: Color = BRASS_DARK) -> void:
	ci.draw_rect(rect, PARCHMENT)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 3, rect.size.x, 3), PARCHMENT_DARK)
	var seed_value := int(rect.position.x * 7.0 + rect.position.y * 13.0)
	var count := clampi(int(rect.size.x * rect.size.y / 90.0), 4, 40)
	for i in count:
		var x := rect.position.x + 2.0 + noise(seed_value + i * 3) * (rect.size.x - 4.0)
		var y := rect.position.y + 2.0 + noise(seed_value + i * 5 + 1) * (rect.size.y - 4.0)
		ci.draw_rect(Rect2(floorf(x), floorf(y), 1, 1), Color(PARCHMENT_STAIN, 0.7))
	ci.draw_rect(rect, rim, false, 1.0)
	ci.draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, 1), Color(1, 1, 1, 0.35))


static func _patina(ci: CanvasItem, rect: Rect2) -> void:
	var seed_value := int(rect.position.x * 5.0 + rect.position.y * 11.0)
	for i in 5:
		var x := rect.position.x + 1.0 + noise(seed_value + i) * (rect.size.x - 2.0)
		var edge_y := rect.position.y + 1.0 if i % 2 == 0 else rect.end.y - 2.0
		ci.draw_rect(Rect2(floorf(x), edge_y, 1, 1), Color(VERDIGRIS, 0.8) if i % 3 == 0 else Color(BRASS_SHADOW, 0.55))


## A flat pixel-art panel: fill with a light top-left edge and a dark bottom-right edge.
static func bevel(ci: CanvasItem, rect: Rect2, fill: Color, light: Color = Color(1, 1, 1, 0.18), shadow: Color = Color(0, 0, 0, 0.35)) -> void:
	ci.draw_rect(rect, fill)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), light)
	ci.draw_rect(Rect2(rect.position, Vector2(1, rect.size.y)), light)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), shadow)
	ci.draw_rect(Rect2(rect.end.x - 1, rect.position.y, 1, rect.size.y), shadow)


## A relic gem: a diamond with a highlight.
static func gem(ci: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([
		centre + Vector2(0, -radius), centre + Vector2(radius, 0), centre + Vector2(0, radius), centre + Vector2(-radius, 0)]), colour)
	ci.draw_colored_polygon(PackedVector2Array([
		centre + Vector2(0, -radius), centre + Vector2(radius, 0), centre]), colour.lightened(0.35))


## A "V" (or inverted) chevron for currents.
static func chevron(ci: CanvasItem, centre: Vector2, size: float, pointing_down: bool, colour: Color) -> void:
	var dy := size * 0.6 if pointing_down else -size * 0.6
	ci.draw_polyline(PackedVector2Array([centre + Vector2(-size, -dy), centre + Vector2(0, dy), centre + Vector2(size, -dy)]), colour, 2.0)


## A drawn X (cancel).
static func cross(ci: CanvasItem, rect: Rect2, colour: Color) -> void:
	var pad := 3.0
	ci.draw_line(rect.position + Vector2(pad, pad), rect.end - Vector2(pad, pad), colour, 2.0)
	ci.draw_line(Vector2(rect.position.x + pad, rect.end.y - pad), Vector2(rect.end.x - pad, rect.position.y + pad), colour, 2.0)


## Deterministic 0..1 noise for placing scenery.
static func noise(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


static func disc(ci: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	ci.draw_circle(centre, radius, colour)


static func triangle(ci: CanvasItem, centre: Vector2, size: float, pointing_down: bool, colour: Color) -> void:
	var dy := size if pointing_down else -size
	ci.draw_colored_polygon(PackedVector2Array([
		centre + Vector2(-size, -dy * 0.7), centre + Vector2(size, -dy * 0.7), centre + Vector2(0, dy * 0.8)]), colour)


## Icons are drawn as shapes: the Web export has no font with star or bolt glyphs.
static func star(ci: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + i * PI / 5.0
		var r := radius if i % 2 == 0 else radius * 0.45
		points.append(centre + Vector2(cos(angle), sin(angle)) * r)
	ci.draw_colored_polygon(points, colour)


static func bolt(ci: CanvasItem, centre: Vector2, size: float, colour: Color) -> void:
	var shape := PackedVector2Array([Vector2(0.3, -1.0), Vector2(-0.5, 0.1), Vector2(-0.05, 0.1),
		Vector2(-0.3, 1.0), Vector2(0.5, -0.1), Vector2(0.05, -0.1)])
	var points := PackedVector2Array()
	for point in shape:
		points.append(centre + point * size)
	ci.draw_colored_polygon(points, colour)


static func text_width(label: String, size: int) -> float:
	return font(size).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(size)).x


## "<star> label", centred on `centre_x`.
static func star_label_centred(ci: CanvasItem, centre_x: float, baseline_y: float, label: String, size: int, colour: Color) -> void:
	var width := text_width(label, size)
	var left := centre_x - (width + size) / 2.0
	star(ci, Vector2(left + size * 0.45, baseline_y - size * 0.38), size * 0.5, colour)
	text(ci, Vector2(left + size, baseline_y), label, size, colour)


## "<star> label", ending at `right_x`.
static func star_label_right(ci: CanvasItem, right_x: float, baseline_y: float, label: String, size: int, colour: Color) -> void:
	var width := text_width(label, size)
	star(ci, Vector2(right_x - width - size * 0.65, baseline_y - size * 0.38), size * 0.5, colour)
	text(ci, Vector2(right_x - width, baseline_y), label, size, colour)


## A button whose label is followed by a lightning bolt (batteries); the figure is set
## in the sans-serif number face.
static func bolt_button(ci: CanvasItem, rect: Rect2, label: String, enabled: bool = true, active: bool = false, size: int = 9) -> void:
	_button_face(ci, rect, enabled, active)
	var figure := size + 2
	var width := number_width(label, figure)
	var left := rect.position.x + (rect.size.x - width - size) / 2.0
	var baseline := rect.position.y + rect.size.y / 2.0 + figure * 0.36
	number(ci, Vector2(left, baseline), label, figure, _button_ink(enabled, active))
	bolt(ci, Vector2(left + width + size * 0.55, rect.position.y + rect.size.y / 2.0), size * 0.5, GOLD if (active or not enabled) else BRASS_SHADOW)
