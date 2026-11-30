extends Control

## Entry scene: builds the session and the screens and shows the right one.
## Command-line user args (after `--`): `--seed=N` picks the trench seed;
## `--demo` lets a scripted player play the run, `--shots=DIR` saves screenshots.
## `--tutorial` forces the teaching levels (`--tutorial-level=N` picks one),
## `--no-tutorial` skips them, `--tutorial-shots=DIR` plays the first lesson's five
## beats and `--lessons-shots=DIR` lessons 2-4, saving a screenshot of each.

var session: GameSession

var game: GameScreen
var intermission: IntermissionScreen
var workbench: WorkbenchScreen
var result: ResultScreen
var offers: OfferOverlay
var brief: BriefOverlay


func _ready() -> void:
	var progress := TutorialProgress.new()
	session = GameSession.new(_seed_from_args(), progress)
	if _skips_brief():
		session.brief.enabled = false
		session.brief.dismiss()
	var lesson := _tutorial_lesson(progress)
	if lesson > 0:
		session.start_tutorial(lesson)
	game = GameScreen.new()
	intermission = IntermissionScreen.new()
	workbench = WorkbenchScreen.new()
	result = ResultScreen.new()
	offers = OfferOverlay.new()
	brief = BriefOverlay.new()
	for screen in [game, intermission, workbench, result, offers, brief]:
		add_child(screen)
		screen.setup(session)
	var feedback := Feedback.new()
	add_child(feedback)
	feedback.setup(session)
	session.screen_changed.connect(_show_screen)
	_show_screen(session.screen)
	if _arg("--polish-shots") != null:
		var polish := PolishDriver.new()
		add_child(polish)
		polish.setup(session, str(_arg("--polish-shots")))
	if _arg("--ledger-shots") != null:
		var ledger := LedgerDriver.new()
		add_child(ledger)
		ledger.setup(session, str(_arg("--ledger-shots")))
	if _arg("--salvage-shots") != null:
		var salvage := SalvageDriver.new()
		add_child(salvage)
		salvage.setup(session, str(_arg("--salvage-shots")))
	if _arg("--lessons-shots") != null:
		var lessons := LessonsDriver.new()
		add_child(lessons)
		lessons.setup(session, str(_arg("--lessons-shots")))
	if _arg("--tutorial-shots") != null:
		var tour := TutorialDriver.new()
		add_child(tour)
		tour.setup(session, str(_arg("--tutorial-shots")))
	if _arg("--demo") != null:
		var driver := DemoDriver.new()
		add_child(driver)
		driver.setup(session, str(_arg("--shots", "")), true)


## Demos and screenshot tours skip the level brief (a tour can force one still).
func _skips_brief() -> bool:
	for flag in ["--demo", "--shots", "--polish-shots", "--salvage-shots", "--ledger-shots", "--tutorial-shots", "--lessons-shots"]:
		if _arg(flag) != null:
			return true
	return false


func _show_screen(screen: int) -> void:
	game.visible = screen == GameSession.SCREEN_DIVING
	intermission.visible = screen == GameSession.SCREEN_INTERMISSION
	workbench.visible = screen == GameSession.SCREEN_WORKBENCH
	result.visible = screen == GameSession.SCREEN_RESULT


## Which scripted lesson to start with (0: a normal level). A first launch begins
## the lessons where the player left off; `--tutorial` forces them (from lesson 1, or
## `--tutorial-level=N`); `--no-tutorial`, `--seed` and `--demo` skip them.
func _tutorial_lesson(progress: TutorialProgress) -> int:
	var forced: Variant = _arg("--tutorial-level")
	if forced != null:
		return clampi(int(forced), 1, TutorialCampaign.LEVEL_COUNT)
	if _arg("--tutorial") != null or _arg("--tutorial-shots") != null or _arg("--lessons-shots") != null:
		return 1
	if _arg("--no-tutorial") != null or _arg("--seed") != null or _arg("--demo") != null or _arg("--polish-shots") != null or _arg("--salvage-shots") != null or _arg("--ledger-shots") != null:
		return 0
	return 0 if progress.is_completed() else progress.next_level()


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
