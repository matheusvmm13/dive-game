extends Control

signal archive_pressed(row: int)
signal scrap_pressed(row: int)
signal tray_pick(row: int, option: int)
signal archive_all_pressed
signal confirm_pressed
signal keep_one(choice: int)


func _ready() -> void:
	$LedgerGauge.position = Vector2(40, 24)
	$StatusLabel.position = Vector2(40, 64)
	$StatusLabel.size = Vector2(720, 480)
	$ArchiveAllButton.position = Vector2(40, 640)
	$ConfirmButton.position = Vector2(240, 640)
	$ArchiveAllButton.pressed.connect(func() -> void: archive_all_pressed.emit())
	$ConfirmButton.pressed.connect(func() -> void: confirm_pressed.emit())
	$ConfirmButton.focus_mode = Control.FOCUS_ALL
	$ConfirmButton.grab_focus()


func show_state(model: BenchModel) -> void:
	if model == null:
		return
	$LedgerGauge.text = "%d/%d" % [model.projected, model.quota]
	var lines := model.status
	for row in model.rows:
		lines += "\n%s  %d pts" % [row.numeral, row.points]
	$StatusLabel.text = lines


func play_slam(_snap: LedgerSnap) -> void:
	pass
