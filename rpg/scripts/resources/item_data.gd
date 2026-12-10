class_name ItemData
extends Resource
## One kind of item: its name, kind, stats, text and icon.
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
}

## How each kind of item is named in its summary.
const EQUIP_TYPE_NAMES: Dictionary[EquipType, String] = {
	EquipType.MAIN_HAND: "One Handed Weapon",
	EquipType.OFF_HAND: "Off hand",
	EquipType.HEAD: "Head piece",
	EquipType.CHEST: "Chest piece",
	EquipType.LEGS: "Leg piece",
	EquipType.FEET: "Feet piece",
	EquipType.HANDS: "Hand piece",
	EquipType.ACCESSORY: "Accessory",
}
const CATEGORY_NAMES: Dictionary[Category, String] = {
	Category.CONSUMABLE: "Consumable",
	Category.QUEST_ITEM: "Quest Item",
	Category.JUNK: "Junk",
	Category.MATERIAL: "Material",
}

## Stable id, the same as the file name: &"iron_sword" for iron_sword.tres.
@export var id: StringName = &""
@export var display_name: String = ""
## Flavor text. Shown in the summary when the item gives no stats.
@export_multiline var description: String = ""
## 16×16 icon, shown in the inventory and on the ground.
@export var icon: Texture2D
@export var equip_type: EquipType = EquipType.NONE
## What the item is when it can't be worn (equip_type NONE).
@export var category: Category = Category.JUNK
## What wearing it adds to the wearer's stats. A stat listed with 0 still shows
## in the summary ("+0 Physical"); a stat left out doesn't.
@export var stat_bonuses: Dictionary[Stats.Stat, int] = {}


## Returns true if the item can be worn in some equipment slot.
func is_equippable() -> bool:
	return equip_type != EquipType.NONE


## Returns what kind of item it is, e.g. "One Handed Weapon" or "Quest Item".
func get_type_name() -> String:
	if is_equippable():
		return EQUIP_TYPE_NAMES[equip_type]
	return CATEGORY_NAMES[category]


## Returns the bonus wearing it gives to a stat (0 if none).
func get_bonus(stat: Stats.Stat) -> int:
	var amount: int = stat_bonuses.get(stat, 0)
	return amount

