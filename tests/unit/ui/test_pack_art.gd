extends GutTest

var _saved_root: String


func before_each() -> void:
	_saved_root = PackArt.root
	PackArt.reset()


func after_each() -> void:
	PackArt.root = _saved_root
	PackArt.reset()


# --- pure slicing ---------------------------------------------------------------------

func _strip(width: int, height: int, cells: int, paint_cell: int = -1) -> Image:
	var image := Image.create(width * cells, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	if paint_cell >= 0:
		for y in range(2, 6):
			for x in range(3, 9):
				image.set_pixel(paint_cell * width + x, y, Color.RED)
	return image


func test_slice_cuts_a_strip_into_equal_cells():
	var cells := PackArt.slice(_strip(10, 8, 4), Vector2i(10, 8))
	assert_eq(cells.size(), 4)
	for cell in cells:
		assert_eq(cell.get_size(), Vector2i(10, 8))


func test_slice_ignores_a_ragged_tail_cell():
	var image := Image.create(35, 8, false, Image.FORMAT_RGBA8)
	assert_eq(PackArt.slice(image, Vector2i(10, 8)).size(), 3)


func test_slice_reads_a_grid_row_by_row():
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	assert_eq(PackArt.slice(image, Vector2i(16, 16)).size(), 4)


func test_union_bounds_covers_every_frames_opaque_pixels():
	var frames: Array[Image] = [_strip(10, 8, 1, 0), _strip(10, 8, 1, -1)]
	frames[1].set_pixel(9, 7, Color.BLUE)
	var box := PackArt.union_bounds(frames)
	assert_eq(box, Rect2i(3, 2, 7, 6))


func test_union_bounds_of_blank_frames_is_the_whole_cell():
	var frames: Array[Image] = [_strip(10, 8, 1)]
	assert_eq(PackArt.union_bounds(frames), Rect2i(0, 0, 10, 8))


func test_trimmed_frames_share_one_size_so_a_loop_does_not_jitter():
	var frames: Array[Image] = [_strip(10, 8, 1, 0), _strip(10, 8, 1, 0)]
	frames[1].set_pixel(8, 5, Color.BLUE)
	var trimmed := PackArt.trim_all(frames)
	assert_eq(trimmed[0].get_size(), trimmed[1].get_size())


# --- the real pack --------------------------------------------------------------------

func test_the_diver_strips_have_the_documented_frame_counts():
	assert_eq(PackArt.frame_count("player_swim"), 7)
	assert_eq(PackArt.frame_count("player_fast"), 5)
	assert_eq(PackArt.frame_count("player_hurt"), 5)
	assert_eq(PackArt.frame_count("player_idle"), 6)
	assert_eq(PackArt.frame_count("player_rush"), 7)


func test_fx_strips_slice_to_their_cells():
	assert_eq(PackArt.frame_count("bubbles"), 4)
	assert_eq(PackArt.frame_count("explosion_small"), 11)


func test_every_diver_frame_is_trimmed_to_the_swimmer_not_the_80_pixel_cell():
	var first := PackArt.frame("player_swim", 0)
	assert_not_null(first)
	assert_lt(first.get_width(), 80)
	assert_lt(first.get_height(), 80)
	for i in PackArt.frame_count("player_swim"):
		assert_eq(PackArt.frame("player_swim", i).get_size(), first.get_size())


func test_frame_indices_wrap_around_the_loop():
	assert_same(PackArt.frame("player_swim", 0), PackArt.frame("player_swim", 7))
	assert_same(PackArt.frame("player_swim", 6), PackArt.frame("player_swim", -1))


func test_the_environment_layers_load_whole():
	assert_eq(PackArt.texture("background").get_size(), Vector2(288, 256))
	assert_eq(PackArt.texture("midground").get_size(), Vector2(960, 512))
	assert_eq(PackArt.texture("tiles").get_size(), Vector2(480, 656))
	assert_eq(PackArt.texture("props").get_size(), Vector2(1024, 496))


func test_tile_and_prop_cells_are_sixteen_pixel_regions_of_their_sheet():
	var cell := PackArt.cell("tiles", 3, 5)
	assert_eq(cell.get_size(), Vector2(16, 16))
	assert_eq(cell.region, Rect2(48, 80, 16, 16))
	assert_eq(PackArt.cell("props", 63, 30).region, Rect2(1008, 480, 16, 16))


func test_a_cell_outside_the_sheet_is_refused():
	assert_null(PackArt.cell("tiles", 30, 0))
	assert_null(PackArt.cell("tiles", 0, 41))
	assert_null(PackArt.cell("tiles", -1, 0))


func test_textures_are_cached():
	assert_same(PackArt.frame("bubbles", 1), PackArt.frame("bubbles", 1))
	assert_same(PackArt.texture("midground"), PackArt.texture("midground"))


func test_every_listed_sheet_is_present_in_the_pack():
	for name in PackArt.names():
		assert_true(PackArt.has(name), name)


# --- fallback -------------------------------------------------------------------------

func test_a_missing_pack_reports_nothing_available_and_never_crashes():
	PackArt.root = "res://assets/does-not-exist/"
	PackArt.reset()
	assert_false(PackArt.has("player_swim"))
	assert_eq(PackArt.frame_count("player_swim"), 0)
	assert_null(PackArt.frame("player_swim", 0))
	assert_null(PackArt.texture("midground"))
	assert_null(PackArt.cell("tiles", 0, 0))


func test_an_unknown_name_is_just_missing():
	assert_false(PackArt.has("kraken"))
	assert_null(PackArt.frame("kraken", 0))
	assert_null(PackArt.texture("kraken"))


func test_the_painters_fall_back_to_the_procedural_atlas_when_the_pack_is_missing():
	PackArt.root = "res://assets/does-not-exist/"
	PackArt.reset()
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		PackArt.draw_diver(holder, Vector2(24, 100), "swim", 1.0)
		AtmospherePainter.paint(holder, UiMetrics.TRENCH, DepthPalette.background(3), 3.0, 1.0))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())


func test_the_painters_draw_the_pack_art_without_errors():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		for pose in ["swim", "fast", "hurt"]:
			PackArt.draw_diver(holder, Vector2(24, 100), pose, 0.7)
		PackArt.draw_fx(holder, "bubbles", Vector2(50, 50), 0.2)
		PackArt.draw_fx(holder, "explosion_small", Vector2(50, 50), 0.4)
		AtmospherePainter.paint(holder, UiMetrics.TRENCH, DepthPalette.background(9), 9.0, 2.0))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())


# --- named prop regions ---------------------------------------------------------------

func test_named_props_are_regions_inside_the_props_sheet():
	var sheet := Rect2(Vector2.ZERO, PackArt.texture("props").get_size())
	for prop in PackArt.PROPS:
		var region := PackArt.prop_region(prop)
		assert_gt(region.size.x, 0.0, prop)
		assert_true(sheet.encloses(region), prop)


func test_each_named_prop_actually_holds_art():
	var image := PackArt.texture("props").get_image()
	for prop in PackArt.PROPS:
		var region := PackArt.prop_region(prop)
		assert_gt(image.get_region(Rect2i(region)).get_used_rect().size.x, 8, prop)


func test_an_unknown_or_missing_prop_has_no_region():
	assert_eq(PackArt.prop_region("kraken"), Rect2())
	PackArt.root = "res://assets/does-not-exist/"
	PackArt.reset()
	assert_eq(PackArt.prop_region("seaweed"), Rect2())


func test_clipped_drawing_never_leaves_the_clip_rect():
	var inter := AtmospherePainter.clip_region(Rect2(-10, 90, 50, 40), Rect2(0, 100, 270, 260), Rect2(300, 200, 50, 40))
	assert_eq(inter[0], Rect2(0, 100, 40, 30))
	assert_eq(inter[1], Rect2(310, 210, 40, 30))
	assert_eq(AtmospherePainter.clip_region(Rect2(400, 0, 10, 10), Rect2(0, 100, 270, 260), Rect2(0, 0, 10, 10)).size(), 0)


# --- the Super Grotto Escape and Underwater Fantasy sheets ---------------------------------

func test_the_grotto_layers_and_tileset_load_whole():
	assert_eq(PackArt.texture("grotto_back").get_size(), Vector2(304, 240))
	assert_eq(PackArt.texture("grotto_far").get_size(), Vector2(352, 240))
	assert_eq(PackArt.texture("grotto_middle").get_size(), Vector2(368, 240))
	assert_eq(PackArt.texture("grotto_tiles").get_size(), Vector2(368, 240))
	assert_eq(PackArt.cell("grotto_tiles", 1, 4).region, Rect2(16, 64, 16, 16))


func test_the_seabed_is_the_fantasy_packs_merged_layer():
	assert_eq(PackArt.texture("seabed").get_size(), Vector2(512, 192))


func test_the_grotto_fx_strips_slice_to_their_cells():
	assert_eq(PackArt.frame_count("pick_feedback"), 7)
	assert_eq(PackArt.frame_count("big_explosion"), 9)


func test_fx_can_be_drawn_at_a_whole_number_zoom():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		PackArt.draw_fx(holder, "pick_feedback", Vector2(40, 40), 0.1, Color.WHITE, 2)
		PackArt.draw_fx(holder, "big_explosion", Vector2(80, 80), 0.2, Color.WHITE, 1))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())


func test_a_missing_second_pack_leaves_the_first_working():
	var saved_root := PackArt.root
	assert_true(PackArt.has("player_swim"))
	assert_true(PackArt.has("grotto_back"))
	PackArt.root = "res://assets/does-not-exist/"
	PackArt.reset()
	assert_false(PackArt.has("grotto_back"))
	assert_false(PackArt.has("seabed"))
	PackArt.root = saved_root


# --- recolouring and cropping for tile textures ---------------------------------------------

func _gradient() -> Image:
	var image := Image.create(4, 1, false, Image.FORMAT_RGBA8)
	for x in 4:
		var v := x / 3.0
		image.set_pixel(x, 0, Color(v, v, v, 1.0))
	return image


func test_recolour_maps_dark_to_light_onto_the_ramp_and_keeps_alpha():
	var ramp: Array[Color] = [Color.RED, Color.GREEN, Color.BLUE]
	var source := _gradient()
	source.set_pixel(1, 0, Color(0.5, 0.5, 0.5, 0.5))
	var result := PackArt.recolour(source, ramp)
	assert_eq(result.get_pixel(0, 0), Color.RED)
	assert_eq(result.get_pixel(3, 0), Color.BLUE)
	assert_almost_eq(result.get_pixel(1, 0).a, 0.5, 0.01, "alpha survives the swap")
	assert_eq(result.get_pixel(1, 0).to_html(false), "00ff00")


func test_recolour_leaves_clear_pixels_clear_and_does_not_touch_the_source():
	var source := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	source.set_pixel(0, 0, Color(0.2, 0.2, 0.2, 1.0))
	var before := source.get_pixel(0, 0)
	var ramp: Array[Color] = [Color.RED]
	var result := PackArt.recolour(source, ramp)
	assert_eq(result.get_pixel(1, 0).a, 0.0)
	assert_eq(source.get_pixel(0, 0), before)
	assert_eq(PackArt.recolour(source, [] as Array[Color]).get_pixel(0, 0), before)


func test_crop_returns_a_region_of_a_sheet_and_null_outside_or_missing():
	var crop := PackArt.crop("tiles", Rect2i(0, 0, 16, 16))
	assert_not_null(crop)
	assert_eq(crop.get_size(), Vector2i(16, 16))
	assert_null(PackArt.crop("tiles", Rect2i(470, 0, 16, 16)), "partly outside the sheet")
	assert_null(PackArt.crop("kraken", Rect2i(0, 0, 4, 4)))
