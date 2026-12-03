extends Control

signal archive_pressed(row: int)
signal scrap_pressed(row: int)
signal tray_pick(row: int, option: int)
signal archive_all_pressed
signal confirm_pressed
signal keep_one(choice: int)

const _ROW := preload("res://src/ui/screens/BenchRow.tscn")
const _PICK := preload("res://src/ui/screens/PickCard.tscn")

var _focus: int = -1


func _ready() -> void:
	$LedgerGauge.position = Vector2(40, 24)
	$StatusLabel.position = Vector2(40, 64)
	$StatusLabel.size = Vector2(900, 40)
	$Rows.position = Vector2(40, 110)
	$Rows.size = Vector2(1000, 430)
	$Tray.position = Vector2(40, 550)
	$Tray.size = Vector2(1000, 48)
	$ArchiveAllButton.position = Vector2(40, 640)
	$ConfirmButton.position = Vector2(240, 640)
	$ArchiveAllButton.pressed.connect(func() -> void: archive_all_pressed.emit())
	$ConfirmButton.pressed.connect(func() -> void: confirm_pressed.emit())
	$ConfirmButton.focus_mode = Control.FOCUS_ALL
	$ConfirmButton.grab_focus()


func show_state(model: BenchModel) -> void:
	if model == null:
		return
	_focus = model.focus
	$LedgerGauge.text = "%d/%d" % [model.projected, model.quota]
	$StatusLabel.text = model.status
	_fit($Rows, _ROW, model.rows.size())
	for i in model.rows.size():
		var row: Variant = $Rows.get_child(i)
		row.setup(model.rows[i])
	_fit($Tray, _PICK, model.tray.size())
	for i in model.tray.size():
		var card: Variant = $Tray.get_child(i)
		card.setup(i, model.tray[i].title)


func _fit(box: Node, scene: PackedScene, count: int) -> void:
	while box.get_child_count() > count:
		var extra := box.get_child(box.get_child_count() - 1)
		box.remove_child(extra)
		extra.queue_free()
	while box.get_child_count() < count:
		var child: Variant = scene.instantiate()
		box.add_child(child)
		if child.has_signal(&"archive_pressed"):
			child.archive_pressed.connect(_on_archive)
			child.scrap_pressed.connect(_on_scrap)
		elif child.has_signal(&"picked"):
			child.picked.connect(_on_pick)


func _on_archive(row: int) -> void:
	archive_pressed.emit(row)


func _on_scrap(row: int) -> void:
	scrap_pressed.emit(row)


func _on_pick(option: int) -> void:
	tray_pick.emit(_focus, option)


func play_slam(_snap: LedgerSnap) -> void:
	pass
