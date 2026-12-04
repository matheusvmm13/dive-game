extends HBoxContainer

signal archive_pressed(row: int)
signal scrap_pressed(row: int)

const RELIC_DIR := "res://assets/sprites/relics/"

var _row: int = -1


func setup(row: BenchModel.Row, compact: bool = false) -> void:
	_row = row.index
	$Badge.text = row.numeral
	$NameLabel.text = row.relic_name if row.relic_name != "" else "Relic"
	var mark := ""
	if row.choice_label != "":
		mark = "  " + row.choice_label
	$PointsLabel.text = "%d pts%s" % [row.points, mark]
	var path := RELIC_DIR + "relic_%s_64.png" % row.relic_id
	$Art.texture = load(path) if row.relic_id != "" and ResourceLoader.exists(path) else load(RELIC_DIR + "relic_hidden_64.png")
	var side := 32 if compact else 64
	$Art.custom_minimum_size = Vector2(side, side)
	$NameLabel.add_theme_font_size_override("font_size", 16 if compact else 24)
	custom_minimum_size.y = side


func _ready() -> void:
	$ArchiveButton.pressed.connect(func() -> void: archive_pressed.emit(_row))
	$ScrapButton.pressed.connect(func() -> void: scrap_pressed.emit(_row))
