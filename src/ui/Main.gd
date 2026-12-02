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
var bench: LegacyBenchScreen
var result: ResultScreen
var offers: OfferOverlay
var brief: BriefOverlay
var stratum_line: Label


func _ready() -> void:
	var player_launch := launch_options == null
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
	else:
		session.start_stratum_run(session.seed_value)
	if player_launch and lesson == 0:
		_attach_saves(session, progress)
	stage = Control.new()
	stage.size = Vector2(UiMetrics.SIZE)
	stage.clip_contents = true
	add_child(stage)
	game = GameScreen.new()
	intermission = IntermissionScreen.new()
	bench = LegacyBenchScreen.new()
	result = ResultScreen.new()
	offers = OfferOverlay.new()
	brief = BriefOverlay.new()
	for screen in [game, intermission, bench, result, offers, brief]:
		stage.add_child(screen)
		screen.setup(session)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	stratum_line = Label.new()
	stratum_line.name = "StratumLine"
	stratum_line.position = Vector2(24, 36)
	stratum_line.add_theme_font_size_override("font_size", 28)
	stratum_line.add_theme_color_override("font_color", Color("F2E2B6"))
	stratum_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stratum_line)
	session.screen_changed.connect(_show_screen)
	session.screen_changed.connect(_refresh_stratum_line)
	_show_screen(session.screen)
	_refresh_stratum_line(session.screen)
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
	bench.visible = screen == GameSession.SCREEN_WORKBENCH
	result.visible = screen == GameSession.SCREEN_RESULT


func _refresh_stratum_line(_screen: int) -> void:
	if stratum_line == null or session == null:
		return
	stratum_line.text = HudModel.from(session).stratum_line()


## A real launch writes profile.json, and run.json only when none is waiting.
## Tests inject launch_options, so they never reach this.
func _attach_saves(game: RunSession, tutorial: TutorialProgress) -> void:
	var store := SaveStore.new("user://")
	var loaded := ProfileSave.load(store, tutorial)
	if loaded["ok"]:
		var profile: ProfileData = loaded["profile"]
		game.run.state.unlocked_tools = profile.unlocked_tools.duplicate()
	if store.exists("run"):
		return
	game.use_save_dir("user://")
