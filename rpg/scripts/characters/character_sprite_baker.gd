class_name CharacterSpriteBaker
extends RefCounted
## Builds character images from a CharacterAppearance.
##
## Each chosen part is recoloured (grey keys → palette colours) and stacked by
## draw_order. Part textures are sprite sheets laid out as CharacterSheet
## describes.
##
## - bake() / bake_image(): one 32×32 frame (idle, facing south), for portraits
##   and the character creator.
## - bake_sheet_image(): the full sheet with all 8 directions.
## - bake_sprite_frames(): SpriteFrames ready for an AnimatedSprite2D or
##   AnimatedSprite3D, with animations named like "walk_ne" (see CharacterSheet).
##
## Part PNGs must be imported with Compress Mode = Lossless (the 2D default),
## otherwise the grey keys get altered and won't be recoloured.

const SIZE: int = CharacterSheet.FRAME_SIZE
const KEY_ACCENT: int = 240
const KEY_BASE: int = 200
const KEY_SHADOW: int = 120
const KEY_DETAIL: int = 60


class _Layer:
	var part: AppearancePart
	var palette: SpritePalette

	func _init(layer_part: AppearancePart, layer_palette: SpritePalette) -> void:
		part = layer_part
		palette = layer_palette


## One idle, south-facing frame as a texture. Missing ids are skipped with a warning.
static func bake(appearance: CharacterAppearance, options: CharacterOptions) -> ImageTexture:
	return ImageTexture.create_from_image(bake_image(appearance, options))


## Same as bake(), but returns the Image (useful for saving to disk or tests).
static func bake_image(appearance: CharacterAppearance, options: CharacterOptions) -> Image:
	return _bake_region(appearance, options, Rect2i(0, 0, SIZE, SIZE))


## The full sheet: CharacterSheet.COLUMNS frames wide, one row per direction
## in CharacterSheet.DIRECTIONS order (west-facing rows are mirrored copies).
static func bake_sheet_image(appearance: CharacterAppearance, options: CharacterOptions) -> Image:
	var width: int = CharacterSheet.COLUMNS * SIZE
	var drawn: Image = _bake_region(appearance, options,
			Rect2i(0, 0, width, CharacterSheet.DRAWN_ROWS * SIZE))
	var sheet: Image = Image.create_empty(width, CharacterSheet.DIRECTIONS.size() * SIZE, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), Vector2i.ZERO)
	for row: int in CharacterSheet.MIRROR_OF:
		var source_row: int = CharacterSheet.MIRROR_OF[row]
		for column: int in CharacterSheet.COLUMNS:
			var frame: Image = drawn.get_region(Rect2i(column * SIZE, source_row * SIZE, SIZE, SIZE))
			frame.flip_x()
			sheet.blit_rect(frame, Rect2i(0, 0, SIZE, SIZE), Vector2i(column * SIZE, row * SIZE))
	return sheet


## SpriteFrames with idle/walk/run in all 8 directions ("idle_s", "run_nw", ...).
static func bake_sprite_frames(appearance: CharacterAppearance, options: CharacterOptions) -> SpriteFrames:
	var texture: ImageTexture = ImageTexture.create_from_image(bake_sheet_image(appearance, options))
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row: int in CharacterSheet.DIRECTIONS.size():
		var direction: StringName = CharacterSheet.DIRECTIONS[row]
		for animation: StringName in CharacterSheet.ANIMATIONS:
			var info: Array = CharacterSheet.ANIMATIONS[animation]
			var animation_name: StringName = CharacterSheet.animation_name(animation, direction)
			frames.add_animation(animation_name)
			frames.set_animation_speed(animation_name, info[2])
			frames.set_animation_loop(animation_name, true)
			for i: int in info[1]:
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2((info[0] + i) * SIZE, row * SIZE, SIZE, SIZE)
				frames.add_frame(animation_name, atlas)
	return frames


static func _bake_region(appearance: CharacterAppearance, options: CharacterOptions, region: Rect2i) -> Image:
	var layers: Array[_Layer] = []
	_add_layer(layers, options.body, options.find_palette(options.skin_tones, appearance.skin), "body")
	_add_layer(layers, options.find_part(options.hair_styles, appearance.hair),
			options.find_palette(options.hair_colors, appearance.hair_color), "hair")
	_add_layer(layers, options.find_part(options.eye_styles, appearance.eyes), null, "eyes")
	_add_layer(layers, options.find_part(options.tops, appearance.top),
			options.find_palette(options.cloth_colors, appearance.top_color), "top")
	_add_layer(layers, options.find_part(options.bottoms, appearance.bottoms),
			options.find_palette(options.cloth_colors, appearance.bottoms_color), "bottoms")
	_add_layer(layers, options.find_part(options.footwear, appearance.footwear),
			options.find_palette(options.leather_colors, appearance.footwear_color), "footwear")

	layers.sort_custom(func(a: _Layer, b: _Layer) -> bool: return a.part.draw_order < b.part.draw_order)

	var result: Image = Image.create_empty(region.size.x, region.size.y, false, Image.FORMAT_RGBA8)
	for layer: _Layer in layers:
		var layer_image: Image = _recolor(_get_image(layer.part.texture, region), layer.palette)
		result.blend_rect(layer_image, Rect2i(Vector2i.ZERO, region.size), Vector2i.ZERO)
	return result


static func _add_layer(layers: Array[_Layer], part: AppearancePart, palette: SpritePalette, label: String) -> void:
	if part == null:
		push_warning("CharacterSpriteBaker: no %s part found, skipping it." % label)
		return
	if part.texture == null:
		return  # A "none" option (e.g. no trousers): nothing to draw.
	layers.append(_Layer.new(part, palette))


## Returns a private RGBA8 copy of part of the texture. Texture2D.get_image()
## can hand back a cached image shared with the texture, so recolouring it in
## place would change the part for every later bake.
static func _get_image(texture: Texture2D, region: Rect2i) -> Image:
	var image := Image.new()
	image.copy_from(texture.get_image())
	if image.is_compressed():
		image.decompress()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	if region != Rect2i(Vector2i.ZERO, image.get_size()):
		image = image.get_region(region)
	return image


## Swaps grey key pixels for palette colours. Non-grey pixels (outline, belt,
## eyes…) are left alone. A null palette leaves the image unchanged.
## Works on the raw bytes because sheets have tens of thousands of pixels.
static func _recolor(image: Image, palette: SpritePalette) -> Image:
	if palette == null:
		return image
	var swaps: Dictionary[int, Color] = {
		KEY_ACCENT: palette.accent, KEY_BASE: palette.base,
		KEY_SHADOW: palette.shadow, KEY_DETAIL: palette.detail,
	}
	var data: PackedByteArray = image.get_data()
	for i: int in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var grey: int = data[i]
		if grey != data[i + 1] or grey != data[i + 2] or not swaps.has(grey):
			continue
		var color: Color = swaps[grey]
		data[i] = color.r8
		data[i + 1] = color.g8
		data[i + 2] = color.b8
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
