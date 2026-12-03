extends GutTest


func test_req_ui_002_shell_has_four_areas_at_1280x720():
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1280)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 720)
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://src/ui/screens/Shell.tscn")
	var shell := (load("res://src/ui/screens/Shell.tscn") as PackedScene).instantiate()
	add_child_autofree(shell)
	assert_not_null(shell.get_node_or_null("Backdrop"))
	assert_not_null(shell.get_node_or_null("ScreenHost/LayoutMargin/MainVBox/PlaySlot/PlayColumn"))
	assert_not_null(shell.get_node_or_null("ScreenHost/SideMeters"))
	assert_not_null(shell.get_node_or_null("ScreenHost/LayoutMargin/MainVBox/ConveyorSlot/ConveyorStrip"))
	assert_not_null(shell.get_node_or_null("ModalHost"))
	assert_not_null(shell.get_node_or_null("Fade"))
	var script := FileAccess.get_file_as_string("res://src/ui/screens/Shell.gd")
	assert_false(script.contains("Main.tscn"))
	var host = load("res://src/session/RunHost.gd").new()
	host.start_seed(7)
	assert_eq(host.seed_value(), 7)
	host.free()
