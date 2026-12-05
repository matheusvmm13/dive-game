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


const RAMPS := {
	&"shallows": ["deep", "trench", "sea", "current", "parchment"],
	&"streets": ["ink-plum", "kelp", "moss", "sage", "parchment"],
	&"tunnels": ["ink", "deep", "kelp-teal", "trench", "current"],
	&"foundations": ["ink-plum", "oxblood", "bronze", "brass", "amber"],
	&"vault": ["ink", "deep", "kelp-teal", "brass", "gold"],
}


func test_req_art_003_each_stratum_has_ramp_backdrop_props() -> void:
	assert_eq(StratumView.ids().size(), 5, "5 strata")
	for id in StratumView.ids():
		var def := StratumView.definition(id)
		assert_not_null(def, "%s has a definition" % id)
		var ramp := StratumView.ramp(id)
		assert_eq(ramp.size(), 5, "%s ramp has 5 colours" % id)
		for i in 5:
			assert_true(ramp[i].is_equal_approx(Palette.colour(RAMPS[id][i])), "%s ramp colour %d is %s" % [id, i, RAMPS[id][i]])
		var layers := StratumView.layers(id)
		assert_not_null(layers.far, "%s far layer" % id)
		assert_not_null(layers.mid, "%s mid layer" % id)
		assert_not_null(layers.silhouette, "%s silhouette" % id)
		assert_eq(layers.props.size(), 3, "%s has 3 story props" % id)
		for prop in layers.props:
			assert_not_null(prop, "%s prop is loaded" % id)


func test_rooms_exist_for_the_non_dive_screens() -> void:
	for screen in [&"bench", &"codex", &"stratum_result", &"run_end"]:
		var room := StratumView.room_for(screen)
		assert_not_null(room, "%s has a room" % screen)
		assert_eq(room.get_size(), Vector2(1280, 720), "%s room is 1280x720" % screen)
	assert_null(StratumView.room_for(&"dive"), "the dive has no room")
	assert_eq(StratumView.id_from_name("Foundations"), &"foundations")
	assert_eq(StratumView.id_from_name("nowhere"), &"")


const DERIVED_DIRS := ["backdrops", "cards", "characters", "fish", "fx", "glyphs", "ledges", "props", "relics", "tools", "ui", "walls"]


func _registry_rows() -> Dictionary:
	var rows := {}
	var text := FileAccess.get_file_as_string("res://docs/ASSET_REGISTRY.md")
	for line in text.split("\n"):
		if not line.begins_with("| `assets/sprites/"):
			continue
		var cells := line.split("|")
		var path := cells[1].strip_edges().trim_prefix("`").trim_suffix("`")
		rows[path] = {"type": cells[3].strip_edges().trim_prefix("`").trim_suffix("`"), "source": cells[4].strip_edges()}
	return rows


func test_req_art_004_every_sprite_has_source_ledger() -> void:
	var rows := _registry_rows()
	var ledger := FileAccess.get_file_as_string("res://docs/SPRITE_FUSION_LEDGER.md")
	var checked := 0
	for dir_name in DERIVED_DIRS:
		var dir_path := "assets/sprites/%s/" % dir_name
		for file_name in DirAccess.get_files_at("res://" + dir_path):
			if not file_name.ends_with(".png"):
				continue
			var path := dir_path + file_name
			checked += 1
			assert_true(rows.has(path), "%s has a registry row" % path)
			if not rows.has(path):
				continue
			assert_false(String(rows[path].source).is_empty(), "%s names a source" % path)
	assert_gt(checked, 200, "the sprite set was found")
	for path in rows:
		if rows[path].type == "SF":
			assert_true(ledger.contains("`%s`" % path) or String(rows[path].source).begins_with("req_"), "%s has a ledger request" % path)
			assert_true(String(rows[path].source).begins_with("req_"), "%s names its request id" % path)
			assert_true(ledger.contains(String(rows[path].source).split(" ")[0]), "%s request is in the ledger" % path)


func test_req_audio_004_asset_list_has_no_voice_files() -> void:
	var voice_words := ["voice", "vo_", "speech", "dialogue", "narrat"]
	for dir_path in ["res://assets/audio/ambient", "res://assets/data/sfx"]:
		for file_name in DirAccess.get_files_at(dir_path):
			for word in voice_words:
				assert_false(file_name.to_lower().contains(word), "%s looks like a voice file" % file_name)
	for file_name in DirAccess.get_files_at("res://assets/audio/ambient"):
		assert_true(file_name.begins_with("ambient_") or file_name.ends_with(".import"), file_name)
