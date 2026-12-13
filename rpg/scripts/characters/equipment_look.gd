class_name EquipmentLook
extends CharacterComponent
## Component: shows what the character wears on its sprite, and takes its
## weapons out in combat (owner, 2026-12-12).
##
## - Worn items (helm, torso, legs, feet, hands, accessories) with a
##   worn_texture are baked into the character's frames like customization
##   parts (CharacterSpriteBaker), each at its slot's draw order, unless the
##   player hid that slot (EquipmentComponent.is_look_shown(), the eye
##   toggles on the character screen).
## - Weapons and shields (main hand, off hand) don't show at first. When the
##   character engages (CombatComponent), each one's held_texture plays its
##   taking-out columns over the character, then follows the character's
##   frames: its sheet has a frame for each of the character's, with the item
##   in the hand wherever the pose puts it. Disengaging plays the taking-out
##   columns backwards (putting them away). Each plays its item's draw_sound
##   or stow_sound (an unsheathing sword, a bow's twang).
## - A two-handed weapon is held in both hands: while it's out the character's
##   frames are baked from the parts' "grip" sheets (CharacterSpriteBaker
##   variant), which have both arms reaching for it.
##
## The frames with the weapons away and with them out are both baked whenever
## the look or the equipment changes, so drawing and sheathing only swap them.
## Once set_look() is called this component owns the sprite's frames: change
## the look through it, not CharacterSpriteBaker.apply_to().
##
## Held items are drawn by Sprite2Ds added to the character's sprite, so they
## follow its height, hops and size (ElevationView). Their frames are
## HELD_SIZE, bigger than the character's, so long weapons aren't cut off. In
## the back views they're drawn behind the character (BEHIND_ROWS). Taking
## them out is hidden during an action (a jump, a climb).
## Art: assets/sprites/characters/gear/ (tools/sprite_gen/build_gear.py).
## See Documentation/CharacterArt.md → "Equipment on the character" and
## Documentation/Combat.md.

## Emitted after the sprite's frames change: a new look, gear put on, taken
## off or hidden, or the weapons coming out or going away. For example to
## refresh a portrait.
signal look_changed

## Where each worn slot's item is stacked among the look's parts
## (AppearancePart draw_order: body 0, trousers 10, footwear 20, skirts 25,
## tops 30, eyes 40, hair 50). Legs go over the trousers, boots over the
## footwear but under a skirt, the torso over the top, gloves and accessories
## over the torso, and the helm over the hair. Weapons and shields aren't
## baked (WEAPON_SLOTS).
const DRAW_ORDERS: Dictionary[EquipmentComponent.Slot, int] = {
	EquipmentComponent.Slot.LEGS: 12,
	EquipmentComponent.Slot.FEET: 22,
	EquipmentComponent.Slot.CHEST: 35,
	EquipmentComponent.Slot.HANDS: 37,
	EquipmentComponent.Slot.ACCESSORY_1: 38,
	EquipmentComponent.Slot.ACCESSORY_2: 39,
	EquipmentComponent.Slot.HEAD: 60,
}
## Draw order of a leg piece that covers the feet (ItemData.covers_feet):
## over the footwear and boots, like a skirt part.
const OVER_FEET_ORDER: int = 25
## Slots that only show in combat, drawn over the character by Sprite2Ds, in
## the order they stack (the shield under the sword).
const WEAPON_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.OFF_HAND,
	EquipmentComponent.Slot.MAIN_HAND,
]
## Slots whose sheets may hide what's under them (a helm over hair that
## would stick out): AppearancePart.has_clear_pixels.
const CLEARING_SLOTS: Array[EquipmentComponent.Slot] = [EquipmentComponent.Slot.HEAD]
## Columns of an item's held_texture after the character's frames: taking it
## out, left to right. Must match build_gear.py (DRAW_COLUMNS).
const DRAW_COLUMNS: int = 3
## Size of a held_texture frame, with the character's frame in its middle.
## Must match build_gear.py (HELD).
const HELD_SIZE: int = 64
## Drawn rows (CharacterSheet.get_drawn_row()) where held items are behind
## the character: the back views (NE, N), where the hands and what they hold
## are on the far side of the body.
const BEHIND_ROWS: Array[int] = [3, 4]
## The parts' sheets with both hands on a two-handed weapon
## (CharacterSpriteBaker variant, e.g. char_body_grip.png).
const GRIP_VARIANT: StringName = &"grip"

## Baked animation name ("walk_ne") -> where its frames are in a part sheet:
## (first column, drawn row, 1 if mirrored). Built once.
static var _frame_places: Dictionary[StringName, Vector3i] = {}

## What the character wears. Without it only the look is shown.
@export var equipment: EquipmentComponent
## Whether the character is in combat. Without it the weapons stay away.
@export var combat: CombatComponent
## Speed of taking the weapons out and putting them away.
@export var frames_per_second: float = 10.0

var _appearance: CharacterAppearance = null
var _options: CharacterOptions = null
## The look and gear with the weapons away, and with them in hand. The same
## frames when no weapon shows.
var _away_frames: SpriteFrames = null
var _out_frames: SpriteFrames = null
## Whether the weapons are coming out (or out).
var _is_out: bool = false
## How far they've been taken out: 0 away, DRAW_COLUMNS in hand.
var _progress: float = 0.0
## Weapon slot -> the sprite its item is drawn on.
var _overlays: Dictionary[EquipmentComponent.Slot, Sprite2D] = {}


static func _static_init() -> void:
	for direction: StringName in CharacterSheet.DIRECTIONS:
		var row := CharacterSheet.get_drawn_row(direction)
		var mirrored := int(CharacterSheet.is_mirrored(direction))
		for animation: StringName in CharacterSheet.ANIMATIONS:
			var first: int = CharacterSheet.ANIMATIONS[animation][0]
			var animation_name := CharacterSheet.animation_name(animation, direction)
			_frame_places[animation_name] = Vector3i(first, row, mirrored)


func _ready() -> void:
	super()
	set_process(false)
	if not has_character():
		return
	if character.sprite == null:
		push_warning("EquipmentLook: the character has no sprite, doing nothing.")
		return
	for slot: EquipmentComponent.Slot in WEAPON_SLOTS:
		var slot_name: String = EquipmentComponent.Slot.keys()[slot]
		_overlays[slot] = _make_overlay("Held" + slot_name.to_pascal_case())
	character.sprite.frame_changed.connect(_on_sprite_frame_changed)
	character.sprite.animation_changed.connect(_on_sprite_frame_changed)
	if equipment != null:
		equipment.changed.connect(_on_equipment_changed)
		equipment.look_shown_changed.connect(_on_equipment_changed)
	if combat != null:
		combat.engaged_changed.connect(_on_engaged_changed)
		_is_out = combat.is_engaged()
		_progress = float(DRAW_COLUMNS) if _is_out else 0.0


func _process(delta: float) -> void:
	var target: float = float(DRAW_COLUMNS) if _is_out else 0.0
	_progress = move_toward(_progress, target, delta * frames_per_second)
	_show_progress()
	if is_equal_approx(_progress, target):
		set_process(false)


## Sets the look the gear is drawn over and bakes the character's frames.
func set_look(appearance: CharacterAppearance, options: CharacterOptions) -> void:
	_appearance = appearance
	_options = options
	_rebake()


## Returns true while the weapons are out or coming out.
func is_armed() -> bool:
	return _is_out


## Takes the weapons out (true) or puts them away (false), as engaging and
## disengaging do. For a character without a CombatComponent whose combat
## state comes from elsewhere (another player's, over the network).
## is_instant: shows them there at once, with no sound (a state that was
## already so, like the first pose of a player who was armed before we saw
## them).
func set_armed(is_now_armed: bool, is_instant: bool = false) -> void:
	if is_now_armed == _is_out:
		return
	_is_out = is_now_armed
	set_process(true)
	if is_instant:
		_progress = float(DRAW_COLUMNS) if _is_out else 0.0
	else:
		_play_draw_sounds()


## Returns the look the gear is drawn over (set_look()), or null before it's
## set. Shared: read it, don't change it.
func get_appearance() -> CharacterAppearance:
	return _appearance


## Bakes the frames with the weapons away and in hand, and shows the right
## ones (which emits look_changed). Does nothing before set_look(), or
## without a sprite (no overlays were made).
func _rebake() -> void:
	if _appearance == null or _options == null or _overlays.is_empty():
		return
	var parts := _get_worn_parts()
	_away_frames = CharacterSpriteBaker.bake_sprite_frames(_appearance, _options, parts)
	for slot: EquipmentComponent.Slot in _overlays:
		_overlays[slot].texture = _get_held_texture(slot)
	var main_hand: ItemData = null
	if equipment != null:
		main_hand = equipment.get_item(EquipmentComponent.Slot.MAIN_HAND)
	var is_gripped: bool = (
			main_hand != null and main_hand.takes_both_hands()
			and _get_held_texture(EquipmentComponent.Slot.MAIN_HAND) != null
	)
	if is_gripped:
		_out_frames = CharacterSpriteBaker.bake_sprite_frames(
				_appearance, _options, parts, GRIP_VARIANT)
	else:
		_out_frames = _away_frames
	_show_progress()


## Returns a part for every worn item that shows, except weapons and shields.
func _get_worn_parts() -> Array[AppearancePart]:
	var parts: Array[AppearancePart] = []
	if equipment == null:
		return parts
	for slot: EquipmentComponent.Slot in DRAW_ORDERS:
		var item := equipment.get_item(slot)
		if item == null or item.worn_texture == null or not equipment.is_look_shown(slot):
			continue
		var part := AppearancePart.new()
		part.id = item.id
		part.texture = item.worn_texture
		part.draw_order = OVER_FEET_ORDER if item.covers_feet else DRAW_ORDERS[slot]
		part.uses_palette = false
		part.has_clear_pixels = slot in CLEARING_SLOTS
		parts.append(part)
	return parts


## Returns the held_texture of a weapon slot's item, or null if there's none
## or the player hid that slot.
func _get_held_texture(slot: EquipmentComponent.Slot) -> Texture2D:
	if equipment == null or not equipment.is_look_shown(slot):
		return null
	var item := equipment.get_item(slot)
	return item.held_texture if item != null else null


## Shows the frames and the held items for how far the weapons are out.
func _show_progress() -> void:
	if _away_frames == null:
		return
	var is_in_hand: bool = _progress >= DRAW_COLUMNS
	var frames := _out_frames if is_in_hand else _away_frames
	if character.sprite.sprite_frames != frames:
		CharacterSpriteBaker.show_frames(character.sprite, frames, character.facing)
		look_changed.emit()
	if is_in_hand:
		_show_held()
		return
	if _progress <= 0.0 or not character.action.is_empty():
		_set_overlays_shown(false)
		return
	var column: int = CharacterSheet.COLUMNS + mini(int(_progress), DRAW_COLUMNS - 1)
	_place_overlays(column, CharacterSheet.get_drawn_row(character.facing),
			CharacterSheet.is_mirrored(character.facing))


## Shows the held items in the frame matching the character's current one.
func _show_held() -> void:
	var sprite := character.sprite
	var place: Vector3i = _frame_places.get(sprite.animation, Vector3i(-1, 0, 0))
	if place.x < 0:
		_set_overlays_shown(false)
		return
	_place_overlays(place.x + sprite.frame, place.y, place.z == 1)


## Shows every overlay with an item at one frame of its held_texture.
func _place_overlays(column: int, row: int, is_flipped: bool) -> void:
	for sprite: Sprite2D in _overlays.values():
		sprite.flip_h = is_flipped
		sprite.frame_coords = Vector2i(column, row)
		sprite.show_behind_parent = row in BEHIND_ROWS
		sprite.offset = character.sprite.offset
		sprite.visible = sprite.texture != null


## Plays each shown weapon's or shield's sound of coming out or going away
## (ItemData.draw_sound, stow_sound), at the character's feet.
func _play_draw_sounds() -> void:
	for slot: EquipmentComponent.Slot in WEAPON_SLOTS:
		if _get_held_texture(slot) == null:
			continue
		var item := equipment.get_item(slot)
		var sound: StringName = item.draw_sound if _is_out else item.stow_sound
		if not sound.is_empty():
			Sounds.play_at(sound, character.get_global_feet_position())


func _make_overlay(sprite_name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = sprite_name
	sprite.hframes = CharacterSheet.COLUMNS + DRAW_COLUMNS
	sprite.vframes = CharacterSheet.DRAWN_ROWS
	sprite.visible = false
	character.sprite.add_child(sprite)
	return sprite


func _set_overlays_shown(is_shown: bool) -> void:
	for sprite: Sprite2D in _overlays.values():
		sprite.visible = is_shown and sprite.texture != null


func _on_equipment_changed(_slot: EquipmentComponent.Slot) -> void:
	_rebake()


## The character's sprite moved on to another frame or animation: the held
## items follow it while they're in hand.
func _on_sprite_frame_changed() -> void:
	if _away_frames != null and _progress >= DRAW_COLUMNS:
		_show_held()


func _on_engaged_changed(is_engaged: bool) -> void:
	set_armed(is_engaged)
