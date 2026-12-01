extends Control

## Entry scene: builds the session and the screens and shows the right one.
## Command-line user args (after `--`): `--seed=N` picks the trench seed;
## `--demo` lets a scripted player play the run, `--shots=DIR` saves screenshots.
## `--tutorial` forces the teaching levels (`--tutorial-level=N` picks one),
## `--no-tutorial` skips them, `--tutorial-shots=DIR` plays the first lesson's five
## beats and `--lessons-shots=DIR` lessons 2-4, saving a screenshot of each.

const GAME_SCREEN := preload("res://scenes/ui/game_screen.tscn")
const INTERMISSION_SCREEN := preload("res://scenes/ui/intermission_screen.tscn")
const WORKBENCH_SCREEN := preload("res://scenes/ui/workbench_screen.tscn")
const RESULT_SCREEN := preload("res://scenes/ui/result_screen.tscn")
const OFFER_OVERLAY := preload("res://scenes/ui/offer_overlay.tscn")

var session: GameSession
## Overridable before entering the tree so tests never touch `user://tutorial.cfg`.
var progress_path: String = TutorialProgress.DEFAULT_PATH
var launch_options: LaunchOptions = null

var game: GameScreen
var intermission: IntermissionScreen
var workbench: WorkbenchScreen
var result: ResultScreen
var offers: OfferOverlay


func _ready() -> void:
	var options := launch_options if launch_options != null else LaunchOptions.from_os()
	var progress: TutorialProgress = null
	if not options.is_automated() and progress_path != "":
		progress = TutorialProgress.new(progress_path)
	session = GameSession.new(options.seed_value(int(Time.get_unix_time_from_system())), progress)
	var lesson := options.tutorial_lesson(progress)
	if lesson > 0:
		session.start_tutorial(lesson)
	game = GAME_SCREEN.instantiate() as GameScreen
	intermission = INTERMISSION_SCREEN.instantiate() as IntermissionScreen
	workbench = WORKBENCH_SCREEN.instantiate() as WorkbenchScreen
	result = RESULT_SCREEN.instantiate() as ResultScreen
	offers = OFFER_OVERLAY.instantiate() as OfferOverlay
	for screen in [game, intermission, workbench, result, offers]:
		add_child(screen)
		screen.setup(session)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	session.screen_changed.connect(_show_screen)
	_show_screen(session.screen)
	if options.arg("--polish-shots") != null:
		var polish := PolishDriver.new()
		add_child(polish)
		polish.setup(session, str(options.arg("--polish-shots")))
	if options.arg("--salvage-shots") != null:
		var salvage := SalvageDriver.new()
		add_child(salvage)
		salvage.setup(session, str(options.arg("--salvage-shots")))
	if options.arg("--lessons-shots") != null:
		var lessons := LessonsDriver.new()
		add_child(lessons)
		lessons.setup(session, str(options.arg("--lessons-shots")))
	if options.arg("--tutorial-shots") != null:
		var tour := TutorialDriver.new()
		add_child(tour)
		tour.setup(session, str(options.arg("--tutorial-shots")))
	if options.arg("--demo") != null:
		var driver := DemoDriver.new()
		add_child(driver)
		driver.setup(session, str(options.arg("--shots", "")), true)


func _show_screen(screen: int) -> void:
	game.visible = screen == GameSession.SCREEN_DIVING
	intermission.visible = screen == GameSession.SCREEN_INTERMISSION
	workbench.visible = screen == GameSession.SCREEN_WORKBENCH
	result.visible = screen == GameSession.SCREEN_RESULT
