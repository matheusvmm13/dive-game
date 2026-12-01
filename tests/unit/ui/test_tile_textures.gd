extends GutTest

var _saved_root: String


func before_each() -> void:
	_saved_root = PackArt.root
	PackArt.reset()
	TileTextures.reset()


func after_each() -> void:
	PackArt.root = _saved_root
	PackArt.reset()
	TileTextures.reset()


func _palette() -> Dictionary:
	var colours := {}
	for key in PackPalette.keys():
		colours[PackPalette.colour(key).to_html(false)] = true
	return colours


func test_every_kind_has_a_solid_sixteen_pixel_square_in_every_variant():
	for kind in TileTextures.Kind.values():
		for variant in TileTextures.VARIANTS:
			var image := TileTextures.image(kind, variant)
			assert_eq(image.get_size(), Vector2i(16, 16), "kind %d variant %d" % [kind, variant])
			for y in 16:
				for x in 16:
					assert_eq(image.get_pixel(x, y).a, 1.0, "solid at %d,%d" % [x, y])


func test_every_pixel_is_a_pack_palette_colour():
	var palette := _palette()
	for kind in TileTextures.Kind.values():
		for variant in TileTextures.VARIANTS:
			var image := TileTextures.image(kind, variant)
			for y in 16:
				for x in 16:
					assert_true(palette.has(image.get_pixel(x, y).to_html(false)), "kind %d variant %d at %d,%d is %s" % [kind, variant, x, y, image.get_pixel(x, y).to_html(false)])


func test_every_kind_has_real_surface_texture_not_a_flat_fill():
	for kind in TileTextures.Kind.values():
		var seen := {}
		var image := TileTextures.image(kind, 0)
		for y in 16:
			for x in 16:
				seen[image.get_pixel(x, y).to_html(false)] = true
		assert_gte(seen.size(), 2, "kind %d has more than one shade" % kind)


func test_kinds_are_told_apart_by_their_material_colours():
	var averages := {}
	for kind in TileTextures.Kind.values():
		var sum := Color(0, 0, 0, 1)
		var image := TileTextures.image(kind, 0)
		for y in 16:
			for x in 16:
				var pixel := image.get_pixel(x, y)
				sum.r += pixel.r
				sum.g += pixel.g
				sum.b += pixel.b
		averages[kind] = Color(sum.r / 256.0, sum.g / 256.0, sum.b / 256.0)
	for a in TileTextures.Kind.values():
		for b in TileTextures.Kind.values():
			if a < b and not (a == TileTextures.Kind.STACK and b == TileTextures.Kind.WALL):
				var distance := Vector3(averages[a].r - averages[b].r, averages[a].g - averages[b].g, averages[a].b - averages[b].b).length()
				assert_gt(distance, 0.05, "kinds %d and %d look different" % [a, b])


func test_the_textures_are_cut_from_the_pack_sheets_by_key():
	for kind in TileTextures.Kind.values():
		var spec := TileTextures.source(kind)
		assert_true(PackArt.SHEETS.has(spec.sheet), "kind %d uses PackArt sheet %s" % [kind, spec.sheet])
		assert_eq(spec.rects.size(), TileTextures.VARIANTS)
	assert_true(PackArt.SHEETS.has("sand"))


func test_without_the_pack_a_grain_square_in_palette_colours_stands_in():
	PackArt.root = "res://does-not-exist/"
	PackArt.reset()
	TileTextures.reset()
	var palette := _palette()
	for kind in TileTextures.Kind.values():
		var image := TileTextures.image(kind, 1)
		assert_eq(image.get_size(), Vector2i(16, 16))
		assert_true(palette.has(image.get_pixel(3, 3).to_html(false)))


func test_textures_are_cached_and_variants_wrap():
	assert_same(TileTextures.texture(TileTextures.Kind.SAND, 1), TileTextures.texture(TileTextures.Kind.SAND, 1))
	assert_same(TileTextures.texture(TileTextures.Kind.SAND, 5), TileTextures.texture(TileTextures.Kind.SAND, 1))
	assert_same(TileTextures.texture(TileTextures.Kind.SAND, -3), TileTextures.texture(TileTextures.Kind.SAND, 1))
