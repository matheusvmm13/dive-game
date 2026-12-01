class_name StageShell
extends Control

## The outer stage: a full-window abyssal backdrop (BackdropPainter) and the 270x480 game
## running in a SubViewport that is scaled (nearest, whole pixels where it can) into a
## centred 9:16 play column. There are no side panels: the meters live inside the column
## (GameScreen's side chrome), so the same screen plays on a phone, a laptop and an itch.io
## iframe. Layout maths lives in StageLayout; this node applies it.

const BACKDROP := PackPalette.ABYSS
const MAIN_SCENE := "res://src/ui/Main.tscn"

## Forwarded to Main before it enters the tree (tests keep `user://` clean).
var progress_path: String = TutorialProgress.DEFAULT_PATH
var launch_options: LaunchOptions = null

var container: SubViewportContainer
var viewport: SubViewport
var main: Control
var layout: StageLayout.Layout


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	RenderingServer.set_default_clear_color(BACKDROP)
	container = SubViewportContainer.new()
	container.stretch = false
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_STOP
	container.size = Vector2(StageLayout.CANVAS)
	add_child(container)
	viewport = SubViewport.new()
	viewport.size = Vector2i(StageLayout.CANVAS)
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.handle_input_locally = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	main = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.progress_path = progress_path
	main.launch_options = launch_options
	viewport.add_child(main)
	resized.connect(_on_resized)
	relayout(size)
	var options := launch_options if launch_options != null else LaunchOptions.from_os()
	if options.arg("--stage-shots") != null:
		var stills := StageDriver.new()
		add_child(stills)
		stills.setup(self, str(options.arg("--stage-shots")))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if layout == null:
		draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
		return
	BackdropPainter.paint(self, layout.backdrop, layout.scale, _depth_row())


func _on_resized() -> void:
	relayout(size)


## Places the play column for a window of this size.
func relayout(window: Vector2) -> void:
	if container == null:
		return
	layout = StageLayout.compute(window)
	container.scale = Vector2.ONE * layout.scale
	container.position = layout.playfield.position
	queue_redraw()


func _depth_row() -> float:
	var game: GameScreen = main.game if main != null else null
	return game.diver_row if game != null else 0.0
