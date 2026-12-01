class_name QuotaGauge
extends Control

## The quota as a gem and a slim bar: gold is banked, the ghost stretch is what the
## backpack could add (a lighter tone), pace ticks cut the bar per dive, and pips under
## it mark the dive. The one figure is the ledger label ("3/8", "0/?/8").

const BAR := Rect2(38, 12, 124, 12)

var _ledger: LedgerModel


func _init() -> void:
	custom_minimum_size = Vector2(172, 56)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(ledger: LedgerModel) -> void:
	_ledger = ledger
	queue_redraw()


func _draw() -> void:
	ChromeStyle.plate(self, Rect2(Vector2.ZERO, size))
	UiKit.gem(self, Vector2(20, 20), 9.0, UiKit.GOLD)
	ChromeStyle.rounded(self, BAR, ChromeStyle.TRACK, 4, ChromeStyle.EDGE_DIM, 1)
	if _ledger == null:
		return
	var inner := BAR.grow(-2)
	var ghost_to := _ledger.ghost_share()
	if ghost_to > 0.0:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * ghost_to, inner.size.y)), Color(UiKit.GOLD, 0.22))
		var sure := _ledger.min_share()
		if sure > 0.0:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x * sure, inner.size.y)), Color(UiKit.GOLD, 0.45))
	var gold := _ledger.gold_share()
	if gold > 0.0:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * gold, inner.size.y)), UiKit.GOLD)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * gold, 1)), UiKit.GOLD.lightened(0.4))
	for tick in _ledger.pace_ticks:
		var x := inner.position.x + inner.size.x * clampf(float(tick) / maxf(_ledger.quota, 1.0), 0.0, 1.0)
		draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0, 0, 0, 0.55), 1.0)
	_pips()
	UiKit.number(self, Vector2(BAR.position.x, 46), _ledger.label, 14, UiKit.GOLD, BAR.size.x, HORIZONTAL_ALIGNMENT_RIGHT)


func _pips() -> void:
	for i in _ledger.pips.size():
		var c := Vector2(14.0 + i * 10.0, 43.0)
		match _ledger.pips[i]:
			LedgerModel.Pip.CURRENT:
				draw_circle(c, 3.5, UiKit.INK)
			LedgerModel.Pip.USED:
				draw_circle(c, 3.0, ChromeStyle.EDGE)
			_:
				draw_arc(c, 3.0, 0.0, TAU, 10, ChromeStyle.EDGE, 1.0)
