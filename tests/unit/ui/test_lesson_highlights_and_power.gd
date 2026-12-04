extends GutTest

## Lesson 1 highlights only the tile the coach lets the player tap, and a Propellers
## card prints the power it will really use (slot, minus carried weight).

const SHELL_SCENE := "res://src/ui/screens/Shell.tscn"

var _viewport: SubViewport
var _shell: Control
var _column: PlayColumn
var _strip: ConveyorStrip


func before_each() -> void:
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(_viewport)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate()
	_viewport.add_child(_shell)
	await wait_process_frames(2)
	Run.start_lesson(1)
	await wait_process_frames(3)
	_column = _shell.get_node("ScreenHost/DiveScreen/PlayColumn")
	_strip = _shell.get_node("ScreenHost/DiveScreen/ConveyorStrip")


func after_each() -> void:
	Run._session = null


func _frames() -> void:
	await wait_process_frames(2)


func test_only_the_tile_the_coach_allows_is_highlighted() -> void:
	Run.card_selected(2)
	await _frames()
	var reachable := Run._session.planner.destinations()
	assert_gt(reachable.size(), 1, "Propellers in slot 3 reach several tiles")
	assert_eq(_column.highlighted_cells(), [Vector2i(3, TrenchLayout.CENTRE)] as Array[Vector2i], "only the tile the lesson asks for is lit")
	Run.tile_chosen(1, TrenchLayout.CENTRE)
	await _frames()
	assert_null(Run._session.planner.focus, "a tile that is not lit cannot be picked")
	Run.tile_chosen(3, TrenchLayout.CENTRE)
	Run.tile_chosen(3, TrenchLayout.CENTRE)
	await wait_seconds(0.5)
	assert_eq(Run._session.resolver().depth, 3, "the lit tile is the one the card moves to")


func test_propellers_card_shows_the_power_it_will_use_with_weight() -> void:
	var s: GameSession = Run._session
	assert_eq(_strip.card_power(3), 3, "no weight: the card shows its slot")
	Run.card_selected(2)
	Run.tile_chosen(3, TrenchLayout.CENTRE)
	Run.tile_chosen(3, TrenchLayout.CENTRE)
	await wait_seconds(0.5)
	Run.card_selected(2)
	Run.card_selected(2)
	await wait_seconds(0.3)
	assert_eq(s.resolver().carried.size(), 1, "the lesson picked a relic up")
	var slot := s.resolver().conveyor.slots.find(ConveyorState.ID_PROPELLERS) + 1
	assert_gt(slot, 1, "Propellers is not at the front")
	var weight := s.resolver().propellers_weight()
	assert_gt(weight, 0, "the relic weighs")
	var expected := PropellersCard.budget(s.resolver(), slot)
	assert_eq(_strip.card_power(slot), expected, "the card shows the real reach, not the slot")
	assert_lt(_strip.card_power(slot), slot, "weight takes power off")
	Run.card_selected(slot - 1)
	await _frames()
	for d in s.planner.destinations():
		assert_lte(absi(d.depth - s.resolver().depth), expected, "no highlighted tile is further than the printed power")
