extends GutTest

## The itch.io embed is an iframe with no scrollbars and touch input: the Web preset must
## fill its parent, stay single-threaded (no special headers on itch) and keep the page
## itself from scrolling or zooming under a finger.

var _config: ConfigFile


func before_all() -> void:
	_config = ConfigFile.new()
	assert_eq(_config.load("res://export_presets.cfg"), OK)


func _option(key: String) -> Variant:
	return _config.get_value("preset.0.options", key)


func test_the_web_preset_exists_and_is_single_threaded():
	assert_eq(_config.get_value("preset.0", "platform"), "Web")
	assert_false(_option("variant/thread_support"))


func test_the_canvas_fills_the_iframe():
	assert_eq(_option("html/canvas_resize_policy"), 2, "adaptive: the canvas follows its parent")
	assert_true(_option("html/focus_canvas_on_start"))


func test_the_page_never_scrolls_or_zooms_and_is_abyss_blue():
	var head: String = _option("html/head_include")
	assert_true(head.contains("overflow:hidden"), "no scrollbars in the iframe")
	assert_true(head.contains("touch-action:none"), "a finger never scrolls or pinch-zooms the page")
	assert_true(head.contains(PackPalette.ABYSS.to_html(false)), "the page behind the canvas is the abyss")
	assert_true((_option("progressive_web_app/background_color") as Color).is_equal_approx(PackPalette.ABYSS))


func test_the_game_is_portrait_and_touch_emulates_the_mouse():
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)
	assert_true(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch"))
