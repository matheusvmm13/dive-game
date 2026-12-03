extends GutTest

## The shell's run host: a quit saves the dive start, Continue loads that seed,
## and the codex model lists 15 relics plus 5 strata.


func test_quit_saves_a_run_continue_reloads_the_seed():
	var dir := "user://shell-flow-test"
	var host = load("res://src/session/RunHost.gd").new()
	host.use_save_dir(dir)
	host.start_seed(7)
	assert_eq(host.seed_value(), 7)
	assert_true(host.view_models().title.continue_enabled)
	host.quit_confirmed()
	var title: TitleModel = host.view_models().title
	assert_eq(title.status_line, "Run saved")
	host.continue_pressed()
	assert_eq(host.seed_value(), 7)
	host.free()
	var store := SaveStore.new(dir)
	store.remove_document("run")


func test_title_without_a_save_says_no_run_saved():
	var host = load("res://src/session/RunHost.gd").new()
	var title: TitleModel = host.view_models().title
	assert_false(title.continue_enabled)
	assert_eq(title.status_line, "No run saved")
	host.free()


func test_skip_marks_the_tutorial_done():
	var path := "user://shell-flow-test/tutorial.cfg"
	var progress := TutorialProgress.new(path)
	progress.reset()
	var host = load("res://src/session/RunHost.gd").new()
	host.set_tutorial(progress)
	host.start_lesson(1)
	assert_false(progress.is_completed())
	host.coach_skipped()
	assert_true(TutorialProgress.new(path).is_completed())
	host.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_seed_field_accepts_focus():
	var screen := (load("res://src/ui/screens/TitleScreen.tscn") as PackedScene).instantiate()
	add_child_autofree(screen)
	var seed := screen.get_node("Menu/SeedEdit") as LineEdit
	assert_eq(seed.focus_mode, Control.FOCUS_ALL)
	seed.grab_focus()
	assert_true(seed.has_focus())


func test_bench_row_emits_archive_and_scrap():
	var screen := (load("res://src/ui/screens/BenchScreen.tscn") as PackedScene).instantiate()
	add_child_autofree(screen)
	var model := BenchModel.new()
	var row := BenchModel.Row.new()
	row.index = 2
	row.numeral = "II"
	row.points = 6
	row.relic_name = "iPod"
	model.rows.append(row)
	model.status = "1 RELIC LEFT TO CHOOSE"
	var archived: Array[int] = []
	var scrapped: Array[int] = []
	screen.archive_pressed.connect(func(index: int) -> void: archived.append(index))
	screen.scrap_pressed.connect(func(index: int) -> void: scrapped.append(index))
	screen.show_state(model)
	screen.get_node("Rows/BenchRow/ArchiveButton").pressed.emit()
	screen.get_node("Rows/BenchRow/ScrapButton").pressed.emit()
	assert_eq(archived, [2])
	assert_eq(scrapped, [2])
	assert_eq(screen.get_node("Rows/BenchRow/NameLabel").text, "iPod")


func test_codex_model_has_twenty_entries():
	ContentLoader.ensure()
	var host = load("res://src/save/ProfileHost.gd").new()
	var codex: CodexModel = host.view_models().codex
	assert_eq(codex.entries.size(), 20)
	assert_eq(codex.progress_line, "0%  Dive to find relics")
	host.free()
