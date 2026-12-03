extends Control

signal entry_opened(id: StringName)
signal detail_closed
signal back_pressed

const _CARD := preload("res://src/ui/screens/CodexCard.tscn")

var _detail_open: bool = false
var _rows: Dictionary = {}


func _ready() -> void:
	$ProgressLabel.position = Vector2(40, 16)
	$NextPickLabel.position = Vector2(40, 48)
	$Grid.position = Vector2(40, 88)
	$Grid.columns = 5
	$EmptyLabel.position = Vector2(40, 660)
	$EmptyLabel.text = "Dive to find relics"
	$ErrorLabel.position = Vector2(40, 660)
	$BackButton.position = Vector2(1080, 660)
	$Detail.position = Vector2(820, 88)
	$Detail.size = Vector2(400, 220)
	$Detail.visible = false
	$BackButton.pressed.connect(func() -> void: back_pressed.emit())
	$BackButton.focus_mode = Control.FOCUS_ALL
	$BackButton.grab_focus()


func show_state(model: CodexModel) -> void:
	if model == null:
		return
	$ProgressLabel.text = model.progress_line
	$NextPickLabel.text = model.next_pick_line
	for child in $Grid.get_children():
		$Grid.remove_child(child)
		child.free()
	_rows = model.entries.duplicate(true)
	var any := false
	var cards: Array[Button] = []
	for id in model.entries:
		var row: Dictionary = model.entries[id]
		var found := bool(row.get("found", false))
		if found:
			any = true
		var card = _CARD.instantiate()
		$Grid.add_child(card)
		card.setup(String(id), String(row.get("name", id)), found, bool(row.get("new", false)))
		card.chosen.connect(_open_id)
		cards.append(card as Button)
	_link_focus(cards)
	$EmptyLabel.visible = not any


func _open_id(id: String) -> void:
	var row: Dictionary = _rows.get(id, {})
	var found := bool(row.get("found", false))
	_open(id, String(row.get("name", id)), String(row.get("flavor", "")), found)


func _open(id: String, title: String, flavor: String, found: bool) -> void:
	_detail_open = true
	$Detail.visible = true
	$Detail/NameLabel.text = title if found else "???"
	$Detail/TextLabel.text = flavor if found else ""
	$Detail/TierBadge.text = ""
	entry_opened.emit(StringName(id))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"cancel"):
		return
	if _detail_open:
		_detail_open = false
		$Detail.visible = false
		detail_closed.emit()
	else:
		back_pressed.emit()
	get_viewport().set_input_as_handled()


func _link_focus(cards: Array[Button]) -> void:
	var columns := 5
	for i in cards.size():
		if i % columns > 0:
			cards[i].focus_neighbor_left = cards[i - 1].get_path()
			cards[i - 1].focus_neighbor_right = cards[i].get_path()
		if i >= columns:
			cards[i].focus_neighbor_top = cards[i - columns].get_path()
			cards[i - columns].focus_neighbor_bottom = cards[i].get_path()
