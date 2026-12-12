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
## The parts layered over the body: [part choice, colour choice] in a
## CharacterAppearance (&"" for a part that isn't recoloured). Stacked by
## their parts' draw_order, not by this order.
const PART_LAYERS: Array[Array] = [
	[&"hair", &"hair_color"],
	[&"eyes", &""],
	[&"top", &"top_color"],
	[&"bottoms", &"bottoms_color"],
	[&"footwear", &"footwear_color"],
]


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
	var height: int = CharacterSheet.DIRECTIONS.size() * SIZE
	var sheet: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), Vector2i.ZERO)
	for row: int in CharacterSheet.MIRROR_OF:
		var source_row: int = CharacterSheet.MIRROR_OF[row]
		for column: int in CharacterSheet.COLUMNS:
			var source := Rect2i(column * SIZE, source_row * SIZE, SIZE, SIZE)
			var frame: Image = drawn.get_region(source)
			frame.flip_x()
			sheet.blit_rect(frame, Rect2i(0, 0, SIZE, SIZE), Vector2i(column * SIZE, row * SIZE))
	return sheet


## Rebakes an AnimatedSprite2D's frames for an appearance, keeping the
## animation it was playing (or idle in facing, if that one is gone).
static func apply_to(
		sprite: AnimatedSprite2D,
		appearance: CharacterAppearance,
		options: CharacterOptions,
		facing: StringName,
) -> void:
	var animation := sprite.animation
	sprite.sprite_frames = bake_sprite_frames(appearance, options)
	if sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)
	else:
		sprite.play(CharacterSheet.animation_name(CharacterSheet.IDLE, facing))


## A copy of a grey-keyed texture with its keys swapped for a palette's
## colours, e.g. a held item's sheet (HeldUmbrella). Bake once and share it.
static func recolor_texture(texture: Texture2D, palette: SpritePalette) -> ImageTexture:
	var region := Rect2i(Vector2i.ZERO, Vector2i(texture.get_width(), texture.get_height()))
	return ImageTexture.create_from_image(_recolor(_get_image(texture, region), palette))


## SpriteFrames with every CharacterSheet animation in all 8 directions
## ("idle_s", "run_nw", "jump_e", ...).
static func bake_sprite_frames(
		appearance: CharacterAppearance,
		options: CharacterOptions,
) -> SpriteFrames:
	var texture := ImageTexture.create_from_image(bake_sheet_image(appearance, options))
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row: int in CharacterSheet.DIRECTIONS.size():
		var direction: StringName = CharacterSheet.DIRECTIONS[row]
		for animation: StringName in CharacterSheet.ANIMATIONS:
			var info: Array = CharacterSheet.ANIMATIONS[animation]
			var animation_name: StringName = CharacterSheet.animation_name(animation, direction)
			frames.add_animation(animation_name)
			frames.set_animation_speed(animation_name, info[2])
			frames.set_animation_loop(animation_name, info[3])
			for i: int in info[1]:
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2((info[0] + i) * SIZE, row * SIZE, SIZE, SIZE)
				frames.add_frame(animation_name, atlas)
	return frames


static func _bake_region(
		appearance: CharacterAppearance,
		options: CharacterOptions,
		region: Rect2i,
) -> Image:
	var layers: Array[_Layer] = []
	var skin := options.find_palette(options.skin_tones, appearance.skin)
	_add_layer(layers, options.body, skin, "body")
	for choices: Array in PART_LAYERS:
		var part_choice: StringName = choices[0]
		var palette := _find_palette(appearance, options, choices[1])
		_add_layer(layers, _find_part(appearance, options, part_choice), palette, part_choice)
	layers.sort_custom(_is_drawn_before)
	var result := Image.create_empty(region.size.x, region.size.y, false, Image.FORMAT_RGBA8)
	for layer: _Layer in layers:
		var layer_image: Image = _recolor(_get_image(layer.part.texture, region), layer.palette)
		result.blend_rect(layer_image, Rect2i(Vector2i.ZERO, region.size), Vector2i.ZERO)
	return result


## Returns the part an appearance chooses for one choice (e.g. &"hair"), or null.
static func _find_part(
		appearance: CharacterAppearance,
		options: CharacterOptions,
		choice: StringName,
) -> AppearancePart:
	var list: Array[AppearancePart] = options.get(CharacterOptions.APPEARANCE_LISTS[choice])
	return CharacterOptions.find_part(list, appearance.get(choice))


## Returns the palette an appearance chooses for one colour choice (e.g.
## &"hair_color"), or null for &"" (a part that isn't recoloured).
static func _find_palette(
		appearance: CharacterAppearance,
		options: CharacterOptions,
		choice: StringName,
) -> SpritePalette:
	if choice.is_empty():
		return null
	var list: Array[SpritePalette] = options.get(CharacterOptions.APPEARANCE_LISTS[choice])
	return CharacterOptions.find_palette(list, appearance.get(choice))


static func _is_drawn_before(a: _Layer, b: _Layer) -> bool:
	return a.part.draw_order < b.part.draw_order


static func _add_layer(
		layers: Array[_Layer],
		part: AppearancePart,
		palette: SpritePalette,
		label: String,
) -> void:
	if part == null:
		push_warning("CharacterSpriteBaker: no %s part found, skipping it." % label)
		return
	if part.texture == null:
		return  # A "none" option (e.g. no trousers): nothing to draw.
	layers.append(_Layer.new(part, palette))


## Returns a private RGBA8 copy of part of the texture. Texture2D.get_image()
## can hand back a cached image shared with the texture, so recolouring it in
## place would change the part for every later bake. Only the region is
## copied (get_region() makes a new image), not the whole sheet.
static func _get_image(texture: Texture2D, region: Rect2i) -> Image:
	var source := texture.get_image()
	if source.is_compressed():
		source = source.duplicate() as Image
		source.decompress()
	var image := source.get_region(region)
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image


## Swaps grey key pixels for palette colours. Non-grey pixels (outline, belt,
## eyes…) are left alone. A null palette leaves the image unchanged.
## Works on the raw bytes because sheets have tens of thousands of pixels.
static func _recolor(image: Image, palette: SpritePalette) -> Image:
	if palette == null:
		return image
	var swaps: Dictionary[int, Color] = {
		KEY_ACCENT: palette.accent,
		KEY_BASE: palette.base,
		KEY_SHADOW: palette.shadow,
		KEY_DETAIL: palette.detail,
	}
	# Grey value -> its replacement as 0xRRGGBB, or -1 to leave it. An array
	# lookup per pixel is much cheaper than a Dictionary lookup.
	var lookup := PackedInt32Array()
	lookup.resize(256)
	lookup.fill(-1)
	for grey: int in swaps:
		var swap: Color = swaps[grey]
		lookup[grey] = (swap.r8 << 16) | (swap.g8 << 8) | swap.b8
	var data: PackedByteArray = image.get_data()
	for i: int in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var grey: int = data[i]
		if grey != data[i + 1] or grey != data[i + 2]:
			continue
		var color: int = lookup[grey]
		if color < 0:
			continue
		data[i] = (color >> 16) & 0xff
		data[i + 1] = (color >> 8) & 0xff
		data[i + 2] = color & 0xff
	return Image.create_from_data(
			image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data
	)


class _Layer:
	var part: AppearancePart
	var palette: SpritePalette

	func _init(layer_part: AppearancePart, layer_palette: SpritePalette) -> void:
		part = layer_part
		palette = layer_palette
