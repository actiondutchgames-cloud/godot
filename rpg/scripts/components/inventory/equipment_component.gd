class_name EquipmentComponent
extends Node
## Component: what a character is wearing, one item per equipment slot.
##
## Each slot takes items of one ItemData.EquipType (both accessory slots take
## accessories). It only stores what's worn; StatsComponent adds up the
## bonuses, and EquipmentLook draws it on the character.
##
## Two-handed weapons (ItemData.is_two_handed) take the off hand too: while
## one is in the main hand the off hand can't hold anything, and one can't be
## put in the main hand while the off hand holds something (take that off
## first; ItemScreen does it for the player). Owner, 2026-12-12.
##
## Dual wielding (a one-handed main-hand weapon in the off hand) is planned
## for later in the game, not at the start: can_dual_wield turns it on.
##
## It also remembers which slots the player chose to hide on the character
## (the eye toggles on the character screen): a hidden item is still worn and
## still counts, it just isn't drawn. Only HIDEABLE_SLOTS can be hidden
## (owner, 2026-12-12).

## Emitted when a slot's item changes.
signal changed(slot: Slot)
## Emitted when a slot is shown or hidden on the character (set_look_shown()).
signal look_shown_changed(slot: Slot)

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
## Slots whose look the player can hide on the character: helm, torso and
## legs (owner, 2026-12-12). Weapons have their own rule: they only show in
## combat (EquipmentLook).
const HIDEABLE_SLOTS: Array[Slot] = [Slot.HEAD, Slot.CHEST, Slot.LEGS]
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

## Whether one-handed main-hand weapons may also go in the off hand (dual
## wielding). Off for now: it's unlocked later in the game (owner,
## 2026-12-12; how is TBD, Documentation/Items.md). TODO: a main-hand weapon
## in the off hand is drawn with its main-hand sheet (EquipmentLook), so it
## shows in the wrong hand until it gets an off-hand look.
@export var can_dual_wield: bool = false

var _items: Dictionary[Slot, ItemData] = {}
## Slots hidden on the character (a set).
var _hidden_looks: Dictionary[Slot, bool] = {}


## Returns the equipment component among an entity's children, or null.
static func find_on(entity: Node) -> EquipmentComponent:
	return NodeUtils.find_child_of_type(entity, EquipmentComponent) as EquipmentComponent


## Returns the item worn in a slot, or null.
func get_item(slot: Slot) -> ItemData:
	var item: ItemData = _items.get(slot, null)
	return item


## Returns true if the item may go in the slot. null (nothing) always may.
## Nothing may go in the off hand while a two-handed weapon is worn.
func can_hold(slot: Slot, item: ItemData) -> bool:
	if item == null:
		return true
	if slot == Slot.OFF_HAND:
		if is_off_hand_blocked():
			return false
		if can_dual_wield and item.equip_type == ItemData.EquipType.MAIN_HAND:
			return not item.takes_both_hands()
	return item.equip_type == SLOT_TYPES[slot]


## Returns true while a two-handed weapon is in the main hand, so the off hand
## can't hold anything (the character screen greys it out).
func is_off_hand_blocked() -> bool:
	var weapon := get_item(Slot.MAIN_HAND)
	return weapon != null and weapon.takes_both_hands()


## Returns what has to come off before item can go in slot: the off-hand item
## when item is a two-handed weapon for the main hand. Null if nothing does.
func get_cleared_by(slot: Slot, item: ItemData) -> ItemData:
	if slot != Slot.MAIN_HAND or item == null or not item.takes_both_hands():
		return null
	return get_item(Slot.OFF_HAND)


## Puts an item in a slot and returns what was there before (or null). Pass
## null to empty the slot. Does nothing, and returns the item, if it doesn't
## fit the slot, or if it's a two-handed weapon and the off hand isn't empty
## (get_cleared_by()).
func equip(slot: Slot, item: ItemData) -> ItemData:
	if not can_hold(slot, item):
		push_warning("EquipmentComponent: %s can't go in %s."
				% [item.id, Slot.keys()[slot]])
		return item
	if get_cleared_by(slot, item) != null:
		push_warning("EquipmentComponent: %s takes both hands; empty the off hand first."
				% item.id)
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
## the item can't be equipped, or can't be right now (an off-hand item while a
## two-handed weapon is worn).
func find_slot_for(item: ItemData) -> int:
	if item == null or not item.is_equippable():
		return -1
	var fallback: int = -1
	for slot: Slot in SLOT_TYPES:
		if not can_hold(slot, item):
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


## Returns true if what's worn in the slot is drawn on the character (the
## player hasn't hidden it). Slots that can't be hidden always are.
func is_look_shown(slot: Slot) -> bool:
	return not _hidden_looks.has(slot)


## Shows or hides a slot's item on the character. Only HIDEABLE_SLOTS can be
## hidden. The choice stays when the item is changed.
func set_look_shown(slot: Slot, is_shown: bool) -> void:
	if not is_shown and not slot in HIDEABLE_SLOTS:
		push_warning("EquipmentComponent: %s can't be hidden." % Slot.keys()[slot])
		return
	if is_shown == is_look_shown(slot):
		return
	if is_shown:
		_hidden_looks.erase(slot)
	else:
		_hidden_looks[slot] = true
	look_shown_changed.emit(slot)
