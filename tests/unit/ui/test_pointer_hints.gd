extends GutTest


func _mouse(emulated: bool = false) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.device = InputEvent.DEVICE_ID_EMULATION if emulated else 0
	return event


func test_a_desktop_starts_with_keycaps_and_a_touchscreen_without():
	assert_true(PointerHints.new(false).keycaps_visible)
	assert_false(PointerHints.new(true).keycaps_visible)


func test_a_real_touch_hides_the_keycaps():
	var hints := PointerHints.new(false)
	assert_true(hints.observe(InputEventScreenTouch.new()))
	assert_false(hints.keycaps_visible)


func test_the_mouse_a_touch_emulates_does_not_bring_them_back():
	var hints := PointerHints.new(true)
	assert_false(hints.observe(_mouse(true)))
	assert_false(hints.keycaps_visible)


func test_a_real_mouse_or_key_brings_them_back():
	var hints := PointerHints.new(true)
	assert_true(hints.observe(_mouse(false)))
	assert_true(hints.keycaps_visible)
	hints.observe(InputEventScreenDrag.new())
	var key := InputEventKey.new()
	key.pressed = true
	assert_true(hints.observe(key))
	assert_true(hints.keycaps_visible)


func test_a_key_release_changes_nothing():
	var hints := PointerHints.new(true)
	var key := InputEventKey.new()
	key.pressed = false
	assert_false(hints.observe(key))
	assert_false(hints.keycaps_visible)
