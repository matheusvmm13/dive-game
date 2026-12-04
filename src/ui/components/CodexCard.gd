extends Button

signal chosen(id: String)

const INK := Color("#111215")
const STRATA := {
	"shallows": preload("res://assets/sprites/backdrops/backdrop_shallows_silhouette_256x112.png"),
	"streets": preload("res://assets/sprites/backdrops/backdrop_streets_silhouette_256x112.png"),
	"tunnels": preload("res://assets/sprites/backdrops/backdrop_tunnels_silhouette_256x128.png"),
	"foundations": preload("res://assets/sprites/backdrops/backdrop_foundations_silhouette_256x128.png"),
	"vault": preload("res://assets/sprites/backdrops/backdrop_vault_silhouette_192x192.png"),
}

var _id: String = ""


func setup(id: String, title: String, found: bool, is_new: bool, art: Texture2D = null) -> void:
	_id = id
	$NameLabel.text = title if found else "???"
	$NewTag.visible = found and is_new
	$Sprite.texture = art if art != null else STRATA.get(id)
	$Sprite.self_modulate = Color.WHITE if found else INK
	tooltip_text = title if found else "Not found yet"


func _ready() -> void:
	pressed.connect(func() -> void: chosen.emit(_id))
