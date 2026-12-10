class_name InventoryComponent
extends Node
## Component: a character's bag, a fixed number of slots that each hold one
## item or nothing (null).
##
## It only stores items. Picking things up is a CollectibleComponent on the
## item; showing the bag is the inventory screen. Items don't stack yet: every
## item takes its own slot.

## Emitted when a slot's item changes.
signal changed(index: int)

## How many slots the bag has. TODO: placeholder (20), to be workshopped.
@export var slot_count: int = 20:
	set(value):
		slot_count = maxi(value, 0)
		_slots.resize(slot_count)

var _slots: Array[ItemData] = []


func _init() -> void:
	_slots.resize(slot_count)


## Returns the inventory component among an entity's children, or null.
static func find_on(entity: Node) -> InventoryComponent:
	if entity == null:
		return null
	for child: Node in entity.get_children():
		if child is InventoryComponent:
			return child as InventoryComponent
	return null


## Returns the item in a slot, or null if it's empty (or out of range).
func get_item(index: int) -> ItemData:
	if index < 0 or index >= _slots.size():
		return null
	return _slots[index]


## Puts an item (or null, to empty it) in a slot, replacing what was there.
func set_item(index: int, item: ItemData) -> void:
	if index < 0 or index >= _slots.size():
		push_error("InventoryComponent: no slot %d." % index)
		return
	if _slots[index] == item:
		return
	_slots[index] = item
	changed.emit(index)


## Puts an item in the first empty slot. Returns false if the bag is full.
func add(item: ItemData) -> bool:
	var index := get_first_empty()
	if item == null or index < 0:
		return false
	set_item(index, item)
	return true


## Takes the item out of a slot and returns it (null if it was empty).
func remove(index: int) -> ItemData:
	var item := get_item(index)
	if item != null:
		set_item(index, null)
	return item


## Swaps the items in two slots.
func swap(first: int, second: int) -> void:
	var item := get_item(first)
	set_item(first, get_item(second))
	set_item(second, item)


## Returns the index of the first empty slot, or -1 if the bag is full.
func get_first_empty() -> int:
	return _slots.find(null)


## Returns true if at least one slot is empty.
func has_space() -> bool:
	return get_first_empty() >= 0
