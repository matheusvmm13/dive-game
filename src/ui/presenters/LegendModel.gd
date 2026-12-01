class_name LegendModel
extends RefCounted

## What the right desktop companion shows: a static legend of slot strength, the
## flush tabs and every terrain kind (each with the same badge the trench draws), plus
## the keyboard shortcuts. Pure data, no rules.

enum Kind { HEADING, ROW, KEY }

class Entry:
	extends RefCounted
	var kind: int
	var title: String
	var text: String = ""
	var badge: TileBadges.Badge = null


static func entries() -> Array[Entry]:
	var found: Array[Entry] = []
	found.append(_heading("BELT"))
	found.append(_row("SLOT = POWER", "Slot N has power N, +1 per battery spent."))
	found.append(_row("FLUSH 3-4", "Cycles the belt, no battery."))
	found.append(_row("FLUSH 5", "Cycles the belt and earns +1 BAT."))
	found.append(_heading("TERRAIN"))
	found.append(_row("SAND", "Costs 1 move. Vanishes between dives.", _badge(TileBadges.Shape.DUNE, TileBadges.SAND)))
	found.append(_row("RELIC I-V", "Salvage power must reach its dots.", TileBadges.for_dots(3)))
	found.append(_row("RUIN STACK", "Many relics, one pack slot.", _badge(TileBadges.Shape.CHEST, TileBadges.STACK)))
	found.append(_row("CORAL", "+1 move to smash it.", _badge(TileBadges.Shape.BRANCH, TileBadges.CORAL)))
	found.append(_row("CURRENT", "Pushes you 1-2 tiles.", _badge(TileBadges.Shape.CHEVRON_DOWN, TileBadges.CURRENT, 1)))
	found.append(_row("VENT", "Gives +2 O2.", _badge(TileBadges.Shape.CONE, TileBadges.VENT)))
	found.append(_heading("KEYS"))
	found.append(_key("1-5", "Pick belt slot"))
	found.append(_key("SPACE", "Confirm"))
	return found


static func shortcut_keys() -> Array[String]:
	var keys: Array[String] = []
	for entry in entries():
		if entry.kind == Kind.KEY:
			keys.append(entry.title)
	return keys


static func _heading(title: String) -> Entry:
	var entry := Entry.new()
	entry.kind = Kind.HEADING
	entry.title = title
	return entry


static func _row(title: String, text: String, badge: TileBadges.Badge = null) -> Entry:
	var entry := Entry.new()
	entry.kind = Kind.ROW
	entry.title = title
	entry.text = text
	entry.badge = badge
	return entry


static func _key(title: String, text: String) -> Entry:
	var entry := Entry.new()
	entry.kind = Kind.KEY
	entry.title = title
	entry.text = text
	return entry


static func _badge(shape: int, colour: Color, chevrons: int = 0) -> TileBadges.Badge:
	var badge := TileBadges.Badge.new()
	badge.shape = shape
	badge.colour = colour
	badge.chevrons = chevrons
	return badge
