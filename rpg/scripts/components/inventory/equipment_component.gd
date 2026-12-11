class_name EquipmentComponent
extends Node
## Component: what a character is wearing, one item per equipment slot.
##
## Each slot takes items of one ItemData.EquipType (both accessory slots take
## accessories). It only stores what's worn; StatsComponent adds up the
## bonuses. Equipment doesn't change the character's look yet.

## Emitted when a slot's item changes.
signal changed(slot: Slot)

## The equipment slots, in the order the inventory screen lists them.
enum Slot {
	MAIN_HAND,
	OFF_HAND,
	HEAD,
	CHEST,
	LEGS,
	FEET,
	HANDS,
	ACCESSORY_1,
	ACCESSORY_2,
}

## Localization key of each slot's name, for the screen (shown in an empty
## slot).
const SLOT_NAMES: Dictionary[Slot, StringName] = {
	Slot.MAIN_HAND: &"equip_slot.main_hand",
	Slot.OFF_HAND: &"equip_slot.off_hand",
	Slot.HEAD: &"equip_slot.head",
	Slot.CHEST: &"equip_slot.chest",
	Slot.LEGS: &"equip_slot.legs",
	Slot.FEET: &"equip_slot.feet",
	Slot.HANDS: &"equip_slot.hands",
	Slot.ACCESSORY_1: &"equip_slot.accessory",
	Slot.ACCESSORY_2: &"equip_slot.accessory",
}
## The kind of item each slot takes.
const SLOT_TYPES: Dictionary[Slot, ItemData.EquipType] = {
	Slot.MAIN_HAND: ItemData.EquipType.MAIN_HAND,
	Slot.OFF_HAND: ItemData.EquipType.OFF_HAND,
	Slot.HEAD: ItemData.EquipType.HEAD,
	Slot.CHEST: ItemData.EquipType.CHEST,
	Slot.LEGS: ItemData.EquipType.LEGS,
	Slot.FEET: ItemData.EquipType.FEET,
	Slot.HANDS: ItemData.EquipType.HANDS,
	Slot.ACCESSORY_1: ItemData.EquipType.ACCESSORY,
	Slot.ACCESSORY_2: ItemData.EquipType.ACCESSORY,
}

var _items: Dictionary[Slot, ItemData] = {}


## Returns the equipment component among an entity's children, or null.
static func find_on(entity: Node) -> EquipmentComponent:
	return NodeUtils.find_child_of_type(entity, EquipmentComponent) as EquipmentComponent


## Returns the item worn in a slot, or null.
func get_item(slot: Slot) -> ItemData:
	var item: ItemData = _items.get(slot, null)
	return item


## Returns true if the item may go in the slot. null (nothing) always may.
func can_hold(slot: Slot, item: ItemData) -> bool:
	return item == null or item.equip_type == SLOT_TYPES[slot]


## Puts an item in a slot and returns what was there before (or null). Pass
## null to empty the slot. Does nothing, and returns the item, if it doesn't
## fit the slot.
func equip(slot: Slot, item: ItemData) -> ItemData:
	if not can_hold(slot, item):
		push_warning("EquipmentComponent: %s can't go in %s."
				% [item.id, Slot.keys()[slot]])
		return item
	var previous := get_item(slot)
	if previous == item:
		return null
	if item == null:
		_items.erase(slot)
	else:
		_items[slot] = item
	changed.emit(slot)
	return previous


## Empties a slot and returns what was in it (or null).
func unequip(slot: Slot) -> ItemData:
	return equip(slot, null)


## Returns the slot an item would go in: the first empty slot that takes it,
## else the first that takes it (its item would be swapped out). Returns -1 if
## the item can't be equipped.
func find_slot_for(item: ItemData) -> int:
	if item == null or not item.is_equippable():
		return -1
	var fallback: int = -1
	for slot: Slot in SLOT_TYPES:
		if SLOT_TYPES[slot] != item.equip_type:
			continue
		if get_item(slot) == null:
			return slot
		if fallback < 0:
			fallback = slot
	return fallback


## Returns what's worn in the slot item would go in (see find_slot_for()):
## the item equipping it would replace. Null if that slot is empty or the item
## can't be worn.
func get_replaced_by(item: ItemData) -> ItemData:
	var slot := find_slot_for(item)
	if slot < 0:
		return null
	return get_item(slot as Slot)


## Returns the armor rating of everything worn.
func get_armor() -> int:
	var total: int = 0
	for item: ItemData in _items.values():
		total += item.armor
	return total


## Returns the damage of the weapon in the main hand (0 with none).
func get_damage() -> int:
	var weapon := get_item(Slot.MAIN_HAND)
	return weapon.damage if weapon != null else 0


## Returns the total bonus every worn item gives to an attribute (the sum of
## its substats).
func get_bonus(stat: Stats.Stat) -> int:
	var total: int = 0
	for substat: Stats.Substat in Stats.SUBSTATS[stat]:
		total += get_substat_bonus(substat)
	return total


## Returns the total bonus every worn item gives to a substat.
func get_substat_bonus(substat: Stats.Substat) -> int:
	var total: int = 0
	for item: ItemData in _items.values():
		total += item.get_substat_bonus(substat)
	return total
