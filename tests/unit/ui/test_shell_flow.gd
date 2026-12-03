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


func test_codex_model_has_twenty_entries():
	ContentLoader.ensure()
	var host = load("res://src/save/ProfileHost.gd").new()
	var codex: CodexModel = host.view_models().codex
	assert_eq(codex.entries.size(), 20)
	assert_eq(codex.progress_line, "0%  Dive to find relics")
	host.free()
