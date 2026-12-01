class_name DepthPalette
extends RefCounted

## Background and accent colours by depth, all from PackPalette. Each
## zone has an anchor colour at its centre row; depths in between blend.

const ZONE_CENTRES: Array[int] = [2, 7, 12, 17]
const ZONE_COLOURS: Array[Color] = [
	PackPalette.SURFACE, # Sunlit
	PackPalette.WATER, # Twilight
	PackPalette.DEEP, # Midnight
	PackPalette.ABYSS, # Abyss
]
const TEAL := PackPalette.FOAM
const CYAN := PackPalette.ACCENT
const AMBER := PackPalette.GOLD


static func background(depth: int) -> Color:
	var last := ZONE_CENTRES.size() - 1
	if depth <= ZONE_CENTRES[0]:
		return ZONE_COLOURS[0]
	if depth >= ZONE_CENTRES[last]:
		return ZONE_COLOURS[last]
	for i in last:
		if depth == ZONE_CENTRES[i + 1]:
			return ZONE_COLOURS[i + 1]
		if depth < ZONE_CENTRES[i + 1]:
			var span := float(ZONE_CENTRES[i + 1] - ZONE_CENTRES[i])
			return ZONE_COLOURS[i].lerp(ZONE_COLOURS[i + 1], (depth - ZONE_CENTRES[i]) / span)
	return ZONE_COLOURS[last]


static func accent(depth: int) -> Color:
	if depth <= TrenchGenerator.SHALLOW_END:
		return TEAL
	if depth > TrenchGenerator.MID_END:
		return AMBER
	return CYAN
