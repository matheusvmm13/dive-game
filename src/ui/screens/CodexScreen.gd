extends Control

signal entry_opened(id: StringName)
signal detail_closed
signal back_pressed

const COLUMNS := 7
const RELIC_DIR := "res://assets/sprites/relics/"
const _CARD := preload("res://src/ui/components/CodexCard.tscn")

var _detail_open: bool = false
var _rows: Dictionary = {}


func _ready() -> void:
	$Grid.columns = COLUMNS
	$EmptyLabel.text = "Dive to find relics"
	_set_detail(false)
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
		card.setup(String(id), String(row.get("name", id)), found, bool(row.get("new", false)), _art(String(id)))
		card.chosen.connect(_open_id)
		cards.append(card as Button)
	_link_focus(cards)
	$EmptyLabel.visible = not any


func _open_id(id: String) -> void:
	var row: Dictionary = _rows.get(id, {})
	var found := bool(row.get("found", false))
	_open(id, row, found)


func _open(id: String, row: Dictionary, found: bool) -> void:
	_set_detail(true)
	$Detail/Body/Sprite.texture = $Grid.get_child(_index_of(id)).get_node("Sprite").texture
	$Detail/Body/Sprite.self_modulate = Color.WHITE if found else Color("#111215")
	$Detail/Body/Text/NameLabel.text = String(row.get("name", id)) if found else "???"
	$Detail/Body/Text/TierBadge.text = ("TIER %d" % CodexModel.tier_of(id)) if found and CodexModel.tier_of(id) > 0 else ""
	$Detail/Body/Text/TextLabel.text = String(row.get("flavor", "")) if found else "Not found yet. Dive to find it."
	entry_opened.emit(StringName(id))


func _art(id: String) -> Texture2D:
	var path := RELIC_DIR + "relic_%s_64.png" % id
	return load(path) if ResourceLoader.exists(path) else null


func _index_of(id: String) -> int:
	return _rows.keys().find(id)


func _set_detail(on: bool) -> void:
	_detail_open = on
	$Detail.visible = on
	$DetailDim.visible = on


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"cancel"):
		return
	if _detail_open:
		_set_detail(false)
		detail_closed.emit()
	else:
		back_pressed.emit()
	get_viewport().set_input_as_handled()


func _link_focus(cards: Array[Button]) -> void:
	var columns := COLUMNS
	for i in cards.size():
		if i % columns > 0:
			cards[i].focus_neighbor_left = cards[i - 1].get_path()
			cards[i - 1].focus_neighbor_right = cards[i].get_path()
		if i >= columns:
			cards[i].focus_neighbor_top = cards[i - columns].get_path()
			cards[i - columns].focus_neighbor_bottom = cards[i].get_path()
