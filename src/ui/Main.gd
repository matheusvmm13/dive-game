extends Control

## Entry scene: builds the session and the screens and shows the right one.
## Command-line user args (after `--`): `--seed=N` picks the trench seed;
## `--demo` lets a scripted player play the run, `--shots=DIR` saves screenshots.
## `--tutorial` forces the first-level tutorial, `--no-tutorial` skips it, and
## `--tutorial-shots=DIR` plays its five beats and saves a screenshot of each.

var session: GameSession

var game: GameScreen
var intermission: IntermissionScreen
var result: ResultScreen
var offers: OfferOverlay


func _ready() -> void:
	var progress := TutorialProgress.new()
	session = GameSession.new(_seed_from_args(), progress)
	if _should_start_tutorial(progress):
		session.start_tutorial()
	game = GameScreen.new()
	intermission = IntermissionScreen.new()
	result = ResultScreen.new()
	offers = OfferOverlay.new()
	for screen in [game, intermission, result, offers]:
		add_child(screen)
		screen.setup(session)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	session.screen_changed.connect(_show_screen)
	_show_screen(session.screen)
	if _arg("--tutorial-shots") != null:
		var tour := TutorialDriver.new()
		add_child(tour)
		tour.setup(session, str(_arg("--tutorial-shots")))
	if _arg("--demo") != null:
		var driver := DemoDriver.new()
		add_child(driver)
		driver.setup(session, str(_arg("--shots", "")), true)


func _show_screen(screen: int) -> void:
	game.visible = screen == GameSession.SCREEN_DIVING
	intermission.visible = screen == GameSession.SCREEN_INTERMISSION
	result.visible = screen == GameSession.SCREEN_RESULT


## First launch teaches; later launches go straight to a normal level. `--tutorial`
## forces it, `--no-tutorial` / `--seed` / `--demo` skip it.
func _should_start_tutorial(progress: TutorialProgress) -> bool:
	if _arg("--tutorial") != null or _arg("--tutorial-shots") != null:
		return true
	if _arg("--no-tutorial") != null or _arg("--seed") != null or _arg("--demo") != null:
		return false
	return not progress.is_completed()


func _seed_from_args() -> int:
	var seed_arg: Variant = _arg("--seed")
	return int(seed_arg) if seed_arg != null else int(Time.get_unix_time_from_system())


## `--name=value` gives the value, a bare `--name` gives true, absent gives `fallback`.
func _arg(name: String, fallback: Variant = null) -> Variant:
	for arg in OS.get_cmdline_user_args():
		if arg == name:
			return true
		if arg.begins_with(name + "="):
			return arg.get_slice("=", 1)
	return fallback
