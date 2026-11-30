class_name TrenchTile
extends RefCounted

## One row of the trench. Terrain features are added per wave.


static func plain() -> TrenchTile:
	return TrenchTile.new()
