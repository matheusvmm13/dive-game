extends Control

## Entry scene: builds the session and screens and shows the active one.
## CLI launch flags live on `LaunchOptions`.

var session: GameSession
## Overridable before entering the tree so tests never touch `user://tutorial.cfg`.
var progress_path: String = TutorialProgress.DEFAULT_PATH
var launch_options: LaunchOptions = null

var stage: Control
var game: GameScreen
var intermission: IntermissionScreen
var workbench: WorkbenchScreen
var result: ResultScreen
var offers: OfferOverlay
var brief: BriefOverlay


func _ready() -> void:
	var options := launch_options if launch_options != null else LaunchOptions.from_os()
	var progress: TutorialProgress = null
	if not options.is_automated() and progress_path != "":
		progress = TutorialProgress.new(progress_path)
	session = GameSession.new(options.seed_value(int(Time.get_unix_time_from_system())), progress)
	if options.skips_brief():
		session.brief.enabled = false
		session.brief.dismiss()
	var lesson := options.tutorial_lesson(progress)
	if lesson > 0:
		session.start_tutorial(lesson)
	stage = Control.new()
	stage.size = Vector2(UiMetrics.SIZE)
	stage.clip_contents = true
	add_child(stage)
	game = GameScreen.new()
	intermission = IntermissionScreen.new()
	workbench = WorkbenchScreen.new()
	result = ResultScreen.new()
	offers = OfferOverlay.new()
	brief = BriefOverlay.new()
	for screen in [game, intermission, workbench, result, offers, brief]:
		stage.add_child(screen)
		screen.setup(session)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	session.screen_changed.connect(_show_screen)
	_show_screen(session.screen)
	resized.connect(_fit_stage)
	_fit_stage()
	if options.arg("--demo") != null:
		var driver := DemoDriver.new()
		add_child(driver)
		driver.setup(session, str(options.arg("--shots", "")), true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#050C16"))


func _fit_stage() -> void:
	if stage == null:
		return
	var canvas := Vector2(UiMetrics.SIZE)
	var s := minf(size.x / canvas.x, size.y / canvas.y)
	if s <= 0.0:
		s = 1.0
	stage.size = canvas
	stage.scale = Vector2(s, s)
	stage.position = ((size - canvas * s) * 0.5).floor()
	queue_redraw()


func _show_screen(screen: int) -> void:
	game.visible = screen == GameSession.SCREEN_DIVING
	intermission.visible = screen == GameSession.SCREEN_INTERMISSION
	workbench.visible = screen == GameSession.SCREEN_WORKBENCH
	result.visible = screen == GameSession.SCREEN_RESULT
