class_name StageShell
extends Control

## The outer stage: a deep-sea frame, the 270x480 game running in a SubViewport that is
## scaled (nearest, whole pixels where it can) into a centred 9:16 playfield, and, on
## windows wide enough, two companion panels that only mirror what the game already
## knows. The portrait HUD inside the canvas stays the source of truth on every platform.
## Layout maths lives in StageLayout; this node applies it.

const FRAME := Color("#060b14")
const MAIN_SCENE := "res://src/ui/Main.tscn"

## Forwarded to Main before it enters the tree (tests keep `user://` clean).
var progress_path: String = TutorialProgress.DEFAULT_PATH
var launch_options: LaunchOptions = null

var container: SubViewportContainer
var viewport: SubViewport
var main: Control
var left: LeftCompanion
var right: RightCompanion
var layout: StageLayout.Layout


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	RenderingServer.set_default_clear_color(FRAME)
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
	left = LeftCompanion.new()
	right = RightCompanion.new()
	for panel in [left, right]:
		add_child(panel)
		panel.setup(main.session)
	resized.connect(_on_resized)
	relayout(size)
	var options := launch_options if launch_options != null else LaunchOptions.from_os()
	if options.arg("--stage-shots") != null:
		var stills := StageDriver.new()
		add_child(stills)
		stills.setup(self, str(options.arg("--stage-shots")))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FRAME)


func _on_resized() -> void:
	relayout(size)


## Places the playfield and the companions for a window of this size.
func relayout(window: Vector2) -> void:
	if container == null:
		return
	layout = StageLayout.compute(window)
	container.scale = Vector2.ONE * layout.scale
	container.position = layout.playfield.position
	_place(left, layout.left)
	_place(right, layout.right)
	queue_redraw()


func _place(panel: Control, rect: Rect2) -> void:
	panel.visible = layout.show_companions
	if not layout.show_companions:
		return
	panel.scale = Vector2.ONE * layout.scale
	panel.size = layout.panel_logical_size(rect)
	panel.position = rect.position
