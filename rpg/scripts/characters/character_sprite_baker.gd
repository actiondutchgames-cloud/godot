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
## The sheet functions take extra parts too: layers that aren't part of the
## look, like worn equipment (EquipmentLook). They're stacked with the look's
## parts by draw_order. A part with has_clear_pixels can hide what's under it:
## its KEY_CLEAR pixels erase the layers below instead of being drawn (a cap
## hiding hair that would stick out over it).
##
## The sheet functions also take a variant: a part (or worn item) with a sheet
## named like its own plus "_<variant>" uses that one instead, e.g.
## char_body_grip.png for &"grip", both hands on a two-handed weapon
## (EquipmentLook). Parts without one use their usual sheet.
##
## Part PNGs must be imported with Compress Mode = Lossless (the 2D default),
## otherwise the grey keys get altered and won't be recoloured.

const SIZE: int = CharacterSheet.FRAME_SIZE
const KEY_ACCENT: int = 240
const KEY_BASE: int = 200
const KEY_SHADOW: int = 120
const KEY_DETAIL: int = 60
## Pure magenta in a part with has_clear_pixels: not drawn, erases what the
## layers under it drew. No art uses this colour.
const KEY_CLEAR := Color8(255, 0, 255)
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

## Variant sheets already looked up: "<sheet path>|<variant>" -> the variant
## sheet, or null if that sheet has none.
static var _variants: Dictionary[String, Texture2D] = {}


## One idle, south-facing frame as a texture. Missing ids are skipped with a warning.
static func bake(appearance: CharacterAppearance, options: CharacterOptions) -> ImageTexture:
	return ImageTexture.create_from_image(bake_image(appearance, options))


## Same as bake(), but returns the Image (useful for saving to disk or tests).
static func bake_image(appearance: CharacterAppearance, options: CharacterOptions) -> Image:
	return _bake_region(appearance, options, Rect2i(0, 0, SIZE, SIZE))


## The full sheet: CharacterSheet.COLUMNS frames wide, one row per direction
## in CharacterSheet.DIRECTIONS order (west-facing rows are mirrored copies).
## extra_parts are stacked with the look's parts (see the class description).
static func bake_sheet_image(
		appearance: CharacterAppearance,
		options: CharacterOptions,
		extra_parts: Array[AppearancePart] = [],
		variant: StringName = &"",
) -> Image:
	var width: int = CharacterSheet.COLUMNS * SIZE
	var drawn: Image = _bake_region(appearance, options,
			Rect2i(0, 0, width, CharacterSheet.DRAWN_ROWS * SIZE),
			extra_parts, variant)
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
## animation it was playing (see show_frames()).
static func apply_to(
		sprite: AnimatedSprite2D,
		appearance: CharacterAppearance,
		options: CharacterOptions,
		facing: StringName,
) -> void:
	show_frames(sprite, bake_sprite_frames(appearance, options), facing)


## Gives an AnimatedSprite2D other baked frames (another look, or the same
## look with weapons out), carrying on where it was: same animation, frame
## and progress through the frame. If the new frames lack that animation, it
## plays idle in facing.
static func show_frames(sprite: AnimatedSprite2D, frames: SpriteFrames, facing: StringName) -> void:
	if sprite.sprite_frames == frames:
		return
	var animation := sprite.animation
	var frame := sprite.frame
	var progress := sprite.frame_progress
	var is_playing := sprite.is_playing()
	sprite.sprite_frames = frames
	if not frames.has_animation(animation):
		sprite.play(CharacterSheet.animation_name(CharacterSheet.IDLE, facing))
		return
	sprite.play(animation)
	sprite.set_frame_and_progress(mini(frame, frames.get_frame_count(animation) - 1), progress)
	if not is_playing:
		sprite.pause()


## A copy of a grey-keyed texture with its keys swapped for a palette's
## colours, e.g. a held item's sheet (HeldUmbrella). Bake once and share it.
static func recolor_texture(texture: Texture2D, palette: SpritePalette) -> ImageTexture:
	var region := Rect2i(Vector2i.ZERO, Vector2i(texture.get_width(), texture.get_height()))
	return ImageTexture.create_from_image(_recolor(_get_image(texture, region), palette))


## SpriteFrames with every CharacterSheet animation in all 8 directions
## ("idle_s", "run_nw", "jump_e", ...). extra_parts are stacked with the
## look's parts, and variant picks other sheets (see the class description).
static func bake_sprite_frames(
		appearance: CharacterAppearance,
		options: CharacterOptions,
		extra_parts: Array[AppearancePart] = [],
		variant: StringName = &"",
) -> SpriteFrames:
	var texture := ImageTexture.create_from_image(
			bake_sheet_image(appearance, options, extra_parts, variant))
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
		extra_parts: Array[AppearancePart] = [],
		variant: StringName = &"",
) -> Image:
	var layers: Array[_Layer] = []
	var skin := options.find_palette(options.skin_tones, appearance.skin)
	_add_layer(layers, options.body, skin, "body")
	for choices: Array in PART_LAYERS:
		var part_choice: StringName = choices[0]
		var palette := _find_palette(appearance, options, choices[1])
		_add_layer(layers, _find_part(appearance, options, part_choice), palette, part_choice)
	for part: AppearancePart in extra_parts:
		_add_layer(layers, part, null, "extra")
	layers.sort_custom(_is_drawn_before)
	var result := Image.create_empty(region.size.x, region.size.y, false, Image.FORMAT_RGBA8)
	for layer: _Layer in layers:
		var texture := _get_variant(layer.part.texture, variant)
		var layer_image: Image = _recolor(_get_image(texture, region), layer.palette)
		if layer.part.has_clear_pixels:
			result = _clear_under(result, layer_image)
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


## Returns a part's sheet for a variant (see the class description): the
## sheet next to it named with "_<variant>" added, or the sheet itself if
## there's none or variant is empty.
static func _get_variant(texture: Texture2D, variant: StringName) -> Texture2D:
	var path := texture.resource_path
	if variant.is_empty() or path.is_empty():
		return texture
	var key := "%s|%s" % [path, variant]
	if not _variants.has(key):
		var variant_path := "%s_%s.%s" % [path.get_basename(), variant, path.get_extension()]
		var found: Texture2D = null
		if ResourceLoader.exists(variant_path):
			found = load(variant_path) as Texture2D
		_variants[key] = found
	var cached: Texture2D = _variants[key]
	return cached if cached != null else texture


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


## Returns result with every pixel erased where layer_image has a KEY_CLEAR
## pixel, and makes those pixels of layer_image see-through so blending it
## draws nothing there. Works on the raw bytes, like _recolor().
static func _clear_under(result: Image, layer_image: Image) -> Image:
	var layer_data: PackedByteArray = layer_image.get_data()
	var result_data: PackedByteArray = result.get_data()
	var is_changed: bool = false
	for i: int in range(0, layer_data.size(), 4):
		if (
				layer_data[i + 3] == 255 and layer_data[i] == KEY_CLEAR.r8
				and layer_data[i + 1] == KEY_CLEAR.g8 and layer_data[i + 2] == KEY_CLEAR.b8
		):
			layer_data[i + 3] = 0
			result_data[i + 3] = 0
			is_changed = true
	if not is_changed:
		return result
	var size := result.get_size()
	layer_image.set_data(size.x, size.y, false, Image.FORMAT_RGBA8, layer_data)
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, result_data)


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
