extends GutTest

const OUTLINE := PackPalette.ROCK_DARK


func _all_names() -> Array[String]:
	var names: Array[String] = []
	names.append_array(PixelAtlas.NAMES)
	return names


func test_every_sprite_has_a_fixed_size_and_a_transparent_corner():
	for sprite in _all_names():
		var image := PixelAtlas.image(sprite)
		assert_eq(image.get_size(), PixelAtlas.size_of(sprite), sprite)
		assert_eq(image.get_pixel(0, 0).a, 0.0, "%s corner" % sprite)


func test_pixels_are_either_solid_or_clear_so_nothing_is_blurry():
	for sprite in _all_names():
		var image := PixelAtlas.image(sprite)
		for y in image.get_height():
			for x in image.get_width():
				var alpha := image.get_pixel(x, y).a
				assert_true(alpha == 0.0 or alpha == 1.0, "%s at %d,%d has alpha %f" % [sprite, x, y, alpha])


func test_every_sprite_is_ringed_by_the_dark_outline():
	for sprite in _all_names():
		var image := PixelAtlas.image(sprite)
		var ring := 0
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(OUTLINE):
					ring += 1
		assert_gt(ring, 8, "%s has an outline" % sprite)


func test_no_opaque_art_pixel_touches_transparency_without_an_outline_between():
	for sprite in _all_names():
		var image := PixelAtlas.image(sprite)
		for y in image.get_height():
			for x in image.get_width():
				var here := image.get_pixel(x, y)
				if here.a == 0.0 or here.is_equal_approx(OUTLINE):
					continue
				for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var other: Vector2i = Vector2i(x, y) + step
					if other.x < 0 or other.y < 0 or other.x >= image.get_width() or other.y >= image.get_height():
						fail_test("%s art touches the image edge at %d,%d" % [sprite, x, y])
						return
					assert_gt(image.get_pixel(other.x, other.y).a, 0.0, "%s open edge at %d,%d" % [sprite, x, y])


func test_the_five_relic_tiers_are_five_different_sprites_of_one_size():
	var seen: Array[PackedByteArray] = []
	for tier in range(1, 6):
		var image := PixelAtlas.image(PixelAtlas.relic_name(tier))
		assert_eq(image.get_size(), PixelAtlas.size_of(PixelAtlas.relic_name(1)))
		assert_false(seen.has(image.get_data()), "tier %d differs from the others" % tier)
		seen.append(image.get_data())


func test_each_relic_tier_wears_its_tier_colour():
	for tier in range(1, 6):
		var image := PixelAtlas.image(PixelAtlas.relic_name(tier))
		assert_true(_has_hue_of(image, UiKit.DOT_COLOURS[tier]), "tier %d" % tier)


func test_relic_names_clamp_to_the_valid_tiers():
	assert_eq(PixelAtlas.relic_name(0), PixelAtlas.relic_name(1))
	assert_eq(PixelAtlas.relic_name(9), PixelAtlas.relic_name(5))


func test_the_diver_has_two_kick_frames_that_differ():
	assert_ne(PixelAtlas.image("diver_0").get_data(), PixelAtlas.image("diver_1").get_data())


func test_textures_are_cached_and_drawing_does_not_error():
	assert_same(PixelAtlas.texture("sub"), PixelAtlas.texture("sub"))
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		PixelAtlas.draw_sub(holder, Vector2(100, 40))
		PixelAtlas.draw_diver(holder, Vector2(20, 40), 1)
		for tier in range(1, 6):
			PixelAtlas.draw_relic(holder, Vector2(10 * tier, 10), tier)
		PixelAtlas.draw_coral(holder, Vector2(10, 60))
		PixelAtlas.draw_current(holder, Vector2(30, 60), true, false)
		PixelAtlas.draw_current(holder, Vector2(50, 60), false, true)
		PixelAtlas.draw_vent(holder, Vector2(70, 60))
		PixelAtlas.draw_ruin(holder, Vector2(90, 60))
		PixelAtlas.draw_sand(holder, Vector2(110, 60)))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_true(holder.is_inside_tree())


func test_the_sub_is_wider_than_a_tile_badge_and_the_diver_fits_a_row():
	assert_gt(PixelAtlas.size_of("sub").x, 30)
	assert_lte(PixelAtlas.size_of("diver_0").y, UiMetrics.ROW_HEIGHT + 2)
	assert_lte(PixelAtlas.size_of("coral").y, 12)
	assert_lte(PixelAtlas.size_of("ruin").y, 12)


func _has_hue_of(image: Image, tone: Color) -> bool:
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.0 and absf(pixel.h - tone.h) < 0.06 and pixel.s > 0.2:
				return true
	return false


func test_the_tile_key_sheet_draws_every_tile_kind_through_the_atlas():
	var sheet := BadgeSheet.new()
	add_child_autofree(sheet)
	await wait_process_frames(3)
	assert_true(sheet.is_inside_tree())


func test_every_badge_shape_maps_to_a_sprite():
	var holder := Control.new()
	add_child_autofree(holder)
	holder.draw.connect(func() -> void:
		for shape in TileBadges.Shape.values():
			var badge := TileBadges.Badge.new()
			badge.shape = shape
			badge.colour = Color.WHITE
			BadgePainter.paint(holder, badge, Vector2(10, 10)))
	holder.queue_redraw()
	await wait_process_frames(2)
	assert_eq(BadgePainter.tier_of(TileBadges.Shape.STAR), 5)
	assert_eq(BadgePainter.tier_of(TileBadges.Shape.CIRCLE), 1)
