class_name BackdropLayer
extends Resource

## One extra picture in a level's backdrop (a reef silhouette, kelp, a ruin), drawn
## between the midground and the seabed. Add as many as you like to LevelData >
## Backdrop layers > Extra layers; the list draws first to last, back to front.

enum Placement {
	## Stretched over the whole screen.
	FILL,
	## Full width, resting on the bottom edge at the picture's own proportions.
	BOTTOM,
}

@export var texture: Texture2D
@export var placement: Placement = Placement.FILL
## Multiplied into the picture: lower the alpha to fade it, tint it bluer to push it back.
@export var tint: Color = Color.WHITE
## Pixels the layer climbs per trench row the diver descends, so deeper layers can move
## more slowly than the shaft (try 0 to 4). It stops after DRIFT_LIMIT pixels.
@export_range(0.0, 8.0, 0.1) var drift: float = 0.0

const DRIFT_LIMIT := 160.0
