extends GutTest

const RELIC_DIR := "res://assets/data/relics/"
const TOOL_DIR := "res://assets/data/tools/"
const CARD_DIR := "res://assets/data/cards/"


func _defs(dir_path: String) -> Array:
	var out: Array = []
	for file_name in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(".tres"):
			out.append(load(dir_path + file_name))
	return out


func test_req_art_005_hidden_and_fifteen_relic_sprites() -> void:
	var hidden: Texture2D = load("res://assets/sprites/relics/relic_hidden_64.png")
	var orb: Texture2D = load("res://assets/sprites/relics/relic_hidden_orb_32.png")
	assert_eq(hidden.get_size(), Vector2(64, 64), "hidden relic is 64 px")
	assert_eq(orb.get_size(), Vector2(32, 32), "world orb is 32 px")
	var relics := _defs(RELIC_DIR)
	assert_eq(relics.size(), 15, "15 relics")
	var seen := {}
	for relic in relics:
		assert_not_null(relic.sprite, "relic %s has a sprite" % relic.id)
		assert_eq(relic.sprite.get_size(), Vector2(64, 64), "relic %s sprite is 64 px" % relic.id)
		assert_false(seen.has(relic.sprite.resource_path), "relic %s has its own sprite" % relic.id)
		seen[relic.sprite.resource_path] = true


func test_req_art_005_cards_and_tools_have_48_px_art() -> void:
	var cards := _defs(CARD_DIR)
	var tools := _defs(TOOL_DIR)
	assert_eq(cards.size(), 5, "5 belt cards")
	assert_eq(tools.size(), 12, "12 tools")
	for def in cards + tools:
		assert_not_null(def.icon, "%s has art" % def.id)
		assert_eq(def.icon.get_size(), Vector2(48, 48), "%s art is 48 px" % def.id)


func test_ledge_tiles_have_sprite_and_stand_point() -> void:
	var tiles := _defs("res://assets/data/tiles/")
	assert_eq(tiles.size(), 12, "12 tile types")
	for tile in tiles:
		assert_not_null(tile.sprite, "tile %s has a ledge sprite" % tile.id)
		assert_eq(tile.sprite.get_size(), Vector2(64, 64), "tile %s ledge is 64 px" % tile.id)
		assert_true(tile.stand_point.x > 0 and tile.stand_point.y > 0, "tile %s has a stand point" % tile.id)
