class_name ItemData
extends Resource
## One kind of item: its name, kind, stats, text and icon. Its name and
## description are localization keys (LocalizationDB); show them with
## get_display_name() and get_description().
##
## Every copy of an item points to the same ItemData, so never change one at
## runtime. Per-copy state (durability, enchantments…) would go somewhere else
## when it's needed.

## Where an item can be worn. NONE: it can't be equipped, and category says
## what it is instead. Equipment slots (EquipmentComponent.Slot) each take one
## of these; both accessory slots take ACCESSORY.
enum EquipType {
	NONE,
	MAIN_HAND,
	OFF_HAND,
	HEAD,
	CHEST,
	LEGS,
	FEET,
	HANDS,
	ACCESSORY,
}

## What an item that can't be worn is. Only used when equip_type is NONE.
enum Category {
	CONSUMABLE,
	QUEST_ITEM,
	JUNK,
	MATERIAL,
	## A bag, pouch or other container: goes in a container slot of the
	## inventory and adds bag_slots slots.
	CONTAINER,
}

## How each kind of item is named in its summary (localization keys).
const EQUIP_TYPE_NAMES: Dictionary[EquipType, StringName] = {
	EquipType.MAIN_HAND: &"item_type.main_hand",
	EquipType.OFF_HAND: &"item_type.off_hand",
	EquipType.HEAD: &"item_type.head",
	EquipType.CHEST: &"item_type.chest",
	EquipType.LEGS: &"item_type.legs",
	EquipType.FEET: &"item_type.feet",
	EquipType.HANDS: &"item_type.hands",
	EquipType.ACCESSORY: &"item_type.accessory",
}
## How a two-handed weapon is named in its summary (localization key).
const TWO_HANDED_NAME: StringName = &"item_type.two_handed"
## Sort groups for "sort bag", in order: things you wear (in EquipType
## order) come first, then these categories in this order.
const SORT_CATEGORY_ORDER: Array[Category] = [
	Category.CONTAINER,
	Category.CONSUMABLE,
	Category.MATERIAL,
	Category.QUEST_ITEM,
	Category.JUNK,
]
## Where an item's .tres is, by its id (file and id share the name).
const PATH_BY_ID: String = "res://data/items/%s.tres"
const CATEGORY_NAMES: Dictionary[Category, StringName] = {
	Category.CONSUMABLE: &"item_category.consumable",
	Category.QUEST_ITEM: &"item_category.quest_item",
	Category.JUNK: &"item_category.junk",
	Category.MATERIAL: &"item_category.material",
	Category.CONTAINER: &"item_category.container",
}

## Stable id, the same as the file name: &"iron_sword" for iron_sword.tres.
@export var id: StringName = &""
## Localization key of the item's name: &"item.<id>.name".
@export var name_key: StringName = &""
## Localization key of its flavor text (&"item.<id>.description"), shown in
## the summary. Empty: no flavor text.
@export var description_key: StringName = &""
## 16×16 icon, shown in the inventory and on the ground.
@export var icon: Texture2D
@export var equip_type: EquipType = EquipType.NONE
## What the item is when it can't be worn (equip_type NONE).
@export var category: Category = Category.JUNK
## Weapons: the damage it deals. TODO: a single number for now (ranges,
## damage types and speed are open). Documentation/Items.md.
@export var damage: int = 0
## Main-hand weapons only: it takes both hands, so nothing can be worn in the
## off hand with it (EquipmentComponent; the off-hand slot is greyed out on
## the character screen). Owner, 2026-12-12.
@export var is_two_handed: bool = false
## Main-hand weapons: how far the wielder's auto attack reaches, in pixels
## from where they stand to the edge of the target (AutoAttackComponent).
## TODO: placeholder per weapon type (owner to tune). Documentation/Combat.md.
@export var attack_range: float = 0.0
## Main-hand weapons: seconds between auto attacks before Dexterity speeds
## them up (Stats.get_attack_speed_multiplier()). 0: not a weapon that
## attacks, and the wielder fights unarmed. TODO: placeholder per weapon type.
@export var attack_speed: float = 0.0
## Main-hand weapons: the sound of an auto attack (a Sounds id).
@export var swing_sound: StringName = &"sfx_weapon_swing"
## Main-hand weapons: the effect an auto attack shows on its target, one of
## AttackView.EFFECTS (&"slash" for blades and clubs, &"stab" for points).
## Empty: none.
@export var attack_effect: StringName = &""
## Weapons that shoot or throw: what flies to the target, one of
## AttackView.PROJECTILES (&"arrow", &"dagger", &"bolt"). The hit lands when it
## arrives. Empty: a melee weapon, the hit lands at once.
@export var projectile: StringName = &""
## Pixels per second the projectile flies. TODO: placeholder per weapon.
@export var projectile_speed: float = 0.0
## Armor pieces: the armor rating it adds while worn.
@export var armor: int = 0
## Containers only: how many bag slots it adds while it's in a container slot.
@export var bag_slots: int = 0
## How rare it is: colours its name, and shows in its kind line.
@export var rarity: Rarity.Tier = Rarity.Tier.COMMON
## What wearing it adds to the wearer's substats. Physical and Mental are the
## sums of these (get_bonus()). A substat listed with 0 still shows in the
## tooltip ("+0 Physical", or "+0 Constitution" once unlocked); one left out
## doesn't. Documentation/Stats.md.
@export var substat_bonuses: Dictionary[Stats.Substat, int] = {}
@export_group("On the character")
## Worn items (not weapons or shields): drawn on the character while worn, a
## part sheet in the CharacterSheet layout (44 columns × 5 rows of 32×32), in
## the item's own colours. Empty: wearing it doesn't show. Made by
## tools/sprite_gen/build_gear.py; Documentation/CharacterArt.md →
## "Equipment on the character".
@export var worn_texture: Texture2D
## Leg pieces: whether it hangs over the feet (a robe skirt to the ground), so
## it's drawn over the footwear and boots instead of under them
## (EquipmentLook.OVER_FEET_ORDER).
@export var covers_feet: bool = false
## Weapons and shields: drawn over the character in combat (EquipmentLook),
## in frames of EquipmentLook.HELD_SIZE with the character's frame in their
## middle, so long weapons aren't cut off. 5 rows like a part sheet; columns
## 0-43 follow the character's frames (in both hands for a two-handed
## weapon), the last EquipmentLook.DRAW_COLUMNS are taking it out. Empty: it
## doesn't show.
@export var held_texture: Texture2D
## Weapons and shields: the sound of taking it out when the character
## engages, and of putting it away (Sounds ids, Documentation/Audio.md).
## Empty: silent.
@export var draw_sound: StringName = &""
@export var stow_sound: StringName = &"sfx_weapon_stow"


## Returns true if the item can be worn in some equipment slot.
func is_equippable() -> bool:
	return equip_type != EquipType.NONE


## Returns true if the item is a weapon that takes both hands.
func takes_both_hands() -> bool:
	return equip_type == EquipType.MAIN_HAND and is_two_handed


## Returns true if the item is a weapon its wielder auto attacks with: one
## for a hand with an attack speed (an off-hand one when dual wielding,
## AutoAttackComponent).
func can_attack() -> bool:
	return (
			(equip_type == EquipType.MAIN_HAND or equip_type == EquipType.OFF_HAND)
			and attack_speed > 0.0
	)


## Returns true if the item is something a quest asks for.
func is_quest_item() -> bool:
	return not is_equippable() and category == Category.QUEST_ITEM


## Returns true if the item is a container that can go in a container slot.
func is_container() -> bool:
	return not is_equippable() and category == Category.CONTAINER


## Returns how many bag slots it adds in a container slot (0 if it isn't a
## container).
func get_bag_slots() -> int:
	return bag_slots if is_container() else 0


## Returns the item with an id, loaded from data/items/, or null if there's
## none. Ids from elsewhere (another player's game over the network) are
## checked first, so only an item's own file can be loaded.
static func load_by_id(item_id: String) -> ItemData:
	if not item_id.is_valid_ascii_identifier():
		return null
	var path := PATH_BY_ID % item_id
	if not ResourceLoader.exists(path):
		return null
	var item := load(path) as ItemData
	if item == null or item.id != StringName(item_id):
		return null
	return item


## Returns true if a should come before b when a bag is sorted: grouped by
## kind (worn items by slot, then containers, consumables, materials, quest
## items, junk), then rarest first, then by name.
static func sort_before(a: ItemData, b: ItemData) -> bool:
	var group_a := a.get_sort_group()
	var group_b := b.get_sort_group()
	if group_a != group_b:
		return group_a < group_b
	if a.rarity != b.rarity:
		return a.rarity > b.rarity
	return a.get_display_name().naturalnocasecmp_to(b.get_display_name()) < 0


## Returns the item's name in the player's language.
func get_display_name() -> String:
	return LocalizationDB.localize(name_key)


## Returns the item's flavor text in the player's language ("" if none).
func get_description() -> String:
	return LocalizationDB.localize(description_key)


## Returns the item's sort group (lower sorts first). See sort_before().
func get_sort_group() -> int:
	if is_equippable():
		return equip_type
	var order := SORT_CATEGORY_ORDER.find(category)
	# A category missing from the list sorts last instead of among worn items.
	if order < 0:
		order = SORT_CATEGORY_ORDER.size()
	return EquipType.size() + order


## Returns what kind of item it is in the player's language, e.g. "One
## Handed Weapon", "Two Handed Weapon" or "Quest Item".
func get_type_name() -> String:
	if takes_both_hands():
		return LocalizationDB.localize(TWO_HANDED_NAME)
	if is_equippable():
		return LocalizationDB.localize(EQUIP_TYPE_NAMES[equip_type])
	return LocalizationDB.localize(CATEGORY_NAMES[category])


## Returns the bonus wearing it gives to an attribute: the sum of that
## attribute's substat bonuses (0 if none).
func get_bonus(stat: Stats.Stat) -> int:
	return Stats.sum_attribute(substat_bonuses, stat)


## Returns the bonus wearing it gives to a substat (0 if none).
func get_substat_bonus(substat: Stats.Substat) -> int:
	var amount: int = substat_bonuses.get(substat, 0)
	return amount


## Returns true if the item lists any of an attribute's substats (even at 0),
## so its tooltip shows a line for that attribute.
func lists_bonus(stat: Stats.Stat) -> bool:
	return Stats.lists_attribute(substat_bonuses, stat)

