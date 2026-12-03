extends HBoxContainer

signal archive_pressed(row: int)
signal scrap_pressed(row: int)

var _row: int = -1


func setup(row: BenchModel.Row) -> void:
	_row = row.index
	$Badge.text = row.numeral
	$NameLabel.text = row.relic_name if row.relic_name != "" else "Relic"
	var mark := ""
	if row.choice_label != "":
		mark = "  " + row.choice_label
	$PointsLabel.text = "%d pts%s" % [row.points, mark]


func _ready() -> void:
	custom_minimum_size = Vector2(720, 36)
	$ArchiveButton.pressed.connect(func() -> void: archive_pressed.emit(_row))
	$ScrapButton.pressed.connect(func() -> void: scrap_pressed.emit(_row))
