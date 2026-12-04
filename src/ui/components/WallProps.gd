class_name WallProps
extends Control

## The shaft behind the ledges (ART_BIBLE 4.1 to 4.3): water, jagged rock walls at both
## edges, the seeded wall props and the floor under the last row. Everything is drawn in
## trench world pixels and scaled by the zoom, so it moves with the camera.

const BAND := 32
const WALL_MIN := 22
const WALL_VAR := 20
const FLOOR_GAP := 84
const PROP_MARGIN := 8
const LEDGE_PX := 64

var stratum: StringName = &"shallows"
var seed_value: int = 1
var last_row: int = 0
var zoom: float = 1.0
var cam_y: float = 0.0
var _props: Array[Texture2D] = []
var _story: Array[Texture2D] = []
var _face: Texture2D = null
var _water: Color = Palette.colour("deep")
var _ink: Color = Palette.colour("ink")
var _placed: Array[Dictionary] = []

const BAND_SCENE := preload("res://src/ui/components/WallBand.tscn")
const PROP_SCENE := preload("res://src/ui/components/PropSprite.tscn")

@onready var water: ColorRect = $Water
@onready var world: Control = $World
@onready var walls: Control = $World/Walls
@onready var props: Control = $World/Props
@onready var floor_tiles: TextureRect = $World/Floor
@onready var floor_edge: ColorRect = $World/FloorEdge
@onready var fish: Fish = $Fish


func configure(stratum_id: StringName, seed_number: int, rows: int) -> void:
	stratum = stratum_id
	seed_value = seed_number
	last_row = rows
	_props = StratumView.wall_props(stratum_id)
	_face = StratumView.wall_face(stratum_id)
	var ramp := StratumView.ramp(stratum_id)
	if not ramp.is_empty():
		_water = ramp[0]
	var layers := StratumView.layers(stratum_id)
	_story = []
	if not layers.is_empty():
		for texture: Texture2D in layers.props:
			if texture != null:
				_story.append(texture)
	_placed = _place()
	water.color = _water
	floor_tiles.texture = _face
	floor_edge.color = _ink
	fish.configure(stratum_id, seed_number)
	_build()


func _ready() -> void:
	resized.connect(_layout)


func set_view(zoom_level: float, camera_y: float) -> void:
	var rescaled := not is_equal_approx(zoom, zoom_level)
	zoom = zoom_level
	cam_y = camera_y
	world.scale = Vector2(zoom, zoom)
	world.position = Vector2(size.x * 0.5, -cam_y * zoom)
	if rescaled:
		_layout()


func floor_y() -> int:
	return TrenchLayout.row_y(seed_value, last_row) + FLOOR_GAP


## World rects of the placed props, for tests and the placement check.
func placed_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for item in _placed:
		rects.append(item.rect)
	return rects


func half_world() -> float:
	return size.x * 0.5 / maxf(zoom, 0.01)


func wall_width(band: int, side: int) -> int:
	return WALL_MIN + int(TrenchLayout.mix(seed_value, band * 2 + (1 if side > 0 else 0), 11) % WALL_VAR)


func _place() -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	var half := 210.0
	for pair in range(0, last_row + 1):
		var top := TrenchLayout.row_y(seed_value, pair)
		var bottom := TrenchLayout.row_y(seed_value, pair + 1) if pair < last_row else top + FLOOR_GAP
		var count := 2 + int(TrenchLayout.mix(seed_value, pair, 21) % 3)
		for k in count:
			var salt := 30 + k * 7
			var side := -1 if TrenchLayout.mix(seed_value, pair, salt) % 2 == 0 else 1
			var texture := _props[int(TrenchLayout.mix(seed_value, pair, salt + 1) % _props.size())]
			_try_place(placed, texture, side, top, bottom, half, pair, salt)
	for index in _story.size():
		var pair := mini(1 + index * 3, maxi(last_row - 1, 0))
		var top := TrenchLayout.row_y(seed_value, pair)
		var side := -1 if (index + seed_value) % 2 == 0 else 1
		var bottom := TrenchLayout.row_y(seed_value, pair + 1)
		for attempt in 4:
			if _try_place(placed, _story[index], side, top, bottom, half, pair, 90 + attempt):
				break
			side = -side
	return placed


func _try_place(placed: Array[Dictionary], texture: Texture2D, side: int, top: int, bottom: int,
		half: float, pair: int, salt: int) -> bool:
	var tex_size := texture.get_size()
	var span := maxf(float(bottom - top) - tex_size.y, 0.0)
	var y := float(top) + float(TrenchLayout.mix(seed_value, pair, salt + 2) % (int(span) + 1))
	var inner := half - wall_width(int(y) / BAND, side) + PROP_MARGIN
	var x := -inner if side < 0 else inner - tex_size.x
	var rect := Rect2(x, y, tex_size.x, tex_size.y)
	if rect.position.y < 0.0 and pair == 0:
		return false
	var clear := rect.grow(PROP_MARGIN)
	for row in range(maxi(pair - 1, 0), mini(pair + 3, last_row + 1)):
		for column in [TrenchLayout.LEFT, TrenchLayout.CENTRE, TrenchLayout.RIGHT]:
			var cx := TrenchLayout.cell_x(seed_value, row, column)
			var ledge := Rect2(cx - LEDGE_PX / 2.0, TrenchLayout.row_y(seed_value, row), LEDGE_PX, LEDGE_PX)
			if clear.intersects(ledge):
				return false
	for other in placed:
		if clear.intersects(other.rect):
			return false
	placed.append({"rect": rect, "texture": texture})
	return true


func _build() -> void:
	for container in [walls, props]:
		for child in container.get_children():
			child.free()
	var floor_top := floor_y()
	for band in range(-5, ceili(float(floor_top) / BAND)):
		for side in [-1, 1]:
			var piece := BAND_SCENE.instantiate() as WallBand
			walls.add_child(piece)
			piece.setup(_face, wall_width(band, side), band, side)
			piece.set_meta(&"band", band)
			piece.set_meta(&"side", side)
	for item in _placed:
		var prop := PROP_SCENE.instantiate() as TextureRect
		props.add_child(prop)
		prop.texture = item.texture
		prop.size = (item.texture as Texture2D).get_size()
		prop.position = (item.rect as Rect2).position
	_layout()


## Walls hug the viewport edge, which is `half_world` away from the centre line at the current zoom.
func _layout() -> void:
	if not is_node_ready() or _face == null:
		return
	world.scale = Vector2(zoom, zoom)
	world.position = Vector2(size.x * 0.5, -cam_y * zoom)
	var half := half_world()
	for piece: WallBand in walls.get_children():
		var band: int = piece.get_meta(&"band")
		var side: int = piece.get_meta(&"side")
		var width := float(wall_width(band, side))
		piece.position = Vector2(-half if side < 0 else half - width - WallBand.EDGE_PX, band * BAND)
	var floor_top := float(floor_y())
	floor_tiles.position = Vector2(-half, floor_top)
	floor_tiles.size = Vector2(half * 2.0, size.y / maxf(zoom, 0.01) + 64.0)
	floor_edge.position = Vector2(-half, floor_top)
	floor_edge.size = Vector2(half * 2.0, 2.0)
