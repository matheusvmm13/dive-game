class_name DepthPalette
extends RefCounted

## Background and accent colours by depth (GDD §0 aesthetic direction). Each
## zone has an anchor colour at its centre row; depths in between blend.

const ZONE_CENTRES: Array[int] = [3, 9, 15, 21]
const ZONE_COLOURS: Array[Color] = [
	Color("#0EA5E9"), # Sunlit Turquoise
	Color("#1E3A8A"), # Twilight Indigo
	Color("#1E1B4B"), # Midnight Violet
	Color("#090D1F"), # Bioluminescent Abyss
]
const TEAL := Color("#2DD4BF")
const CYAN := Color("#22D3EE")
const AMBER := Color("#FBBF24")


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
	var zone := clampi(TrenchGenerator.zone_of(maxi(depth, 1)), 1, 4)
	match zone:
		1:
			return TEAL
		4:
			return AMBER
	return CYAN
