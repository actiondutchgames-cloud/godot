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
## Sort groups for "sort bag", in order: things you wear (in EquipType
## order) come first, then these categories in this order.
const SORT_CATEGORY_ORDER: Array[Category] = [
	Category.CONTAINER,
	Category.CONSUMABLE,
	Category.MATERIAL,
	Category.QUEST_ITEM,
	Category.JUNK,
]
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


## Returns true if the item can be worn in some equipment slot.
func is_equippable() -> bool:
	return equip_type != EquipType.NONE


## Returns true if the item is a container that can go in a container slot.
func is_container() -> bool:
	return not is_equippable() and category == Category.CONTAINER


## Returns how many bag slots it adds in a container slot (0 if it isn't a
## container).
func get_bag_slots() -> int:
	return bag_slots if is_container() else 0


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
## Handed Weapon" or "Quest Item".
func get_type_name() -> String:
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

