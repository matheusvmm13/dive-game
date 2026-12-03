class_name ContentFactory
extends RefCounted

const CATALOG_PATH := "res://assets/data/catalog.tres"


static func real() -> GameContent:
	return ContentLoader.load_catalog(CATALOG_PATH)


static func small() -> GameContent:
	var content := GameContent.new()
	var card := GameContent.CardInfo.new()
	card.id = &"salvage"
	card.display_name = "Salvage"
	card.default_slot = 3
	content.cards[card.id] = card
	content.max_o2 = 25
	content.belt_size = 5
	return content
