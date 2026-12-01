extends Control

## Entry scene: session + screen stack. CLI flags live on `LaunchOptions`.

const GAME_SCREEN := preload("res://scenes/ui/game_screen.tscn")
const INTERMISSION_SCREEN := preload("res://scenes/ui/intermission_screen.tscn")
const WORKBENCH_SCREEN := preload("res://scenes/ui/workbench_screen.tscn")
const RESULT_SCREEN := preload("res://scenes/ui/result_screen.tscn")
const OFFER_OVERLAY := preload("res://scenes/ui/offer_overlay.tscn")

## Screenshot drivers keyed by CLI flag (`--demo` is special-cased below).
var _shot_drivers := {
	"--polish-shots": PolishDriver,
	"--salvage-shots": SalvageDriver,
	"--lessons-shots": LessonsDriver,
	"--tutorial-shots": TutorialDriver,
}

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
	for flag in _shot_drivers:
		if options.arg(flag) != null:
			var driver: Node = _shot_drivers[flag].new()
			add_child(driver)
			driver.setup(session, str(options.arg(flag)))
	if options.arg("--demo") != null:
		var demo := DemoDriver.new()
		add_child(demo)
		demo.setup(session, str(options.arg("--shots", "")), true)


func _show_screen(screen: int) -> void:
	game.visible = screen == GameSession.SCREEN_DIVING
	intermission.visible = screen == GameSession.SCREEN_INTERMISSION
	workbench.visible = screen == GameSession.SCREEN_WORKBENCH
	result.visible = screen == GameSession.SCREEN_RESULT
