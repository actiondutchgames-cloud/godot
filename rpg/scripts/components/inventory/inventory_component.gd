class_name InventoryComponent
extends Node
## Component: a character's bag and money. base_slot_count slots, plus the
## slots of the container (pouch, bag) in its container slot. Each slot holds
## one item or nothing (null).
##
## Slot order: the base slots first, then each container's slots in container
## slot order. Putting a container in, taking one out or swapping two moves
## the slots after it, so callers re-read every slot on layout_changed.
## A container can only come out (or be swapped for a smaller one) when the
## slots it would take away are empty, and never trades places with an item
## stored in its own slots. See Documentation/Items.md → "Containers".
##
## It only stores items. Picking things up is a CollectibleComponent on the
## item; showing the bag is the inventory screen. Items don't stack yet: every
## item takes its own slot.

## Emitted when a slot's item changes.
signal changed(index: int)
## Emitted when containers changed: slot count and positions may have
## changed, so every slot should be read again.
signal layout_changed
## Emitted when currency changes.
signal currency_changed(new_amount: int)

## How many container slots the bag has: one (owner, 2026-12-11). The code
## handles more, should that change.
const CONTAINER_SLOT_COUNT: int = 1

## Slots the bag has without containers. Can only change while no container
## is in (the containers' slots come after the base slots). TODO: placeholder
## (20).
@export var base_slot_count: int = 20:
	set(value):
		if _get_container_capacity() > 0:
			push_error("InventoryComponent: take containers out before resizing the bag.")
			return
		base_slot_count = maxi(value, 0)
		_slots.resize(base_slot_count)

## Money, in the game's one currency for now. TODO: currency kinds and names
## are open (Documentation/Items.md).
@export var currency: int = 0:
	set(value):
		if value == currency:
			return
		currency = value
		currency_changed.emit(currency)

var _slots: Array[ItemData] = []
## The container in each container slot, or null.
var _containers: Array[ItemData] = []


func _init() -> void:
	_containers.resize(CONTAINER_SLOT_COUNT)
	_slots.resize(base_slot_count)


## Returns the inventory component among an entity's children, or null.
static func find_on(entity: Node) -> InventoryComponent:
	return NodeUtils.find_child_of_type(entity, InventoryComponent) as InventoryComponent


## Returns how many slots the bag has now, containers included.
func get_slot_count() -> int:
	return _slots.size()


## Returns the item in a slot, or null if it's empty (or out of range).
func get_item(index: int) -> ItemData:
	if not _has_slot(index):
		return null
	return _slots[index]


## Puts an item (or null, to empty it) in a slot, replacing what was there.
func set_item(index: int, item: ItemData) -> void:
	if not _has_slot(index):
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


## Returns the index of the first slot (the bag or a container's slots)
## holding an item with the same id as item, or -1 if there is none.
func find(item: ItemData) -> int:
	if item == null:
		return -1
	for index: int in _slots.size():
		if _slots[index] != null and _slots[index].id == item.id:
			return index
	return -1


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


## Sorts the bag, containers' slots included: items are packed from the first
## slot, grouped and ordered by ItemData.sort_before().
func sort_items() -> void:
	var items: Array[ItemData] = []
	for item: ItemData in _slots:
		if item != null:
			items.append(item)
	items.sort_custom(ItemData.sort_before)
	for index: int in _slots.size():
		set_item(index, items[index] if index < items.size() else null)


## Returns the container in a container slot, or null.
func get_container(container_index: int) -> ItemData:
	if not _has_container_slot(container_index):
		return null
	return _containers[container_index]


## Returns the first empty container slot, or -1.
func get_first_empty_container() -> int:
	return _containers.find(null)


## Returns true if a bag slot's item and a container slot's container can
## trade places (either may be empty). See swap_with_container().
func can_swap_with_container(index: int, container_index: int) -> bool:
	return _find_swap_target(index, container_index) >= 0


## Trades the item in a bag slot with the container in a container slot:
## the bag item (a container, or nothing) goes in the container slot, and the
## old container goes where the bag item was. Returns false, changing
## nothing, if it isn't allowed (see the class notes).
func swap_with_container(index: int, container_index: int) -> bool:
	var target := _find_swap_target(index, container_index)
	if target < 0:
		return false
	var incoming := _slots[index]
	var outgoing := _containers[container_index]
	_slots[index] = null
	_resize_range(container_index, _get_capacity(incoming))
	_containers[container_index] = incoming
	_slots[target] = outgoing
	layout_changed.emit()
	return true


## Swaps the containers in two container slots. Their slots, and the items
## in them, move with them.
func swap_containers(first: int, second: int) -> void:
	if first == second or not _has_container_slot(first) or not _has_container_slot(second):
		return
	var ranges: Array[Array] = []
	for container_index: int in CONTAINER_SLOT_COUNT:
		var start := _get_range_start(container_index)
		var capacity := _get_capacity(_containers[container_index])
		ranges.append(_slots.slice(start, start + capacity))
	var moved_range: Array = ranges[first]
	ranges[first] = ranges[second]
	ranges[second] = moved_range
	var moved_container := _containers[first]
	_containers[first] = _containers[second]
	_containers[second] = moved_container
	_slots.resize(base_slot_count)
	for items: Array in ranges:
		_slots.append_array(items)
	layout_changed.emit()


## Takes a container out to the first bag slot that can take it. Returns
## false if there's none, or its own slots still hold items.
func take_out_container(container_index: int) -> bool:
	for index: int in _slots.size():
		if _slots[index] == null and can_swap_with_container(index, container_index):
			return swap_with_container(index, container_index)
	return false


## Returns where the old container lands if bag slot index and container slot
## container_index trade places, or -1 if they can't.
func _find_swap_target(index: int, container_index: int) -> int:
	if not _has_slot(index) or not _has_container_slot(container_index):
		return -1
	var incoming := _slots[index]
	var outgoing := _containers[container_index]
	if incoming == null and outgoing == null:
		return -1
	if incoming != null and not incoming.is_container():
		return -1
	var start := _get_range_start(container_index)
	var old_capacity := _get_capacity(outgoing)
	var new_capacity := _get_capacity(incoming)
	# A container can't trade places with something stored inside it.
	if index >= start and index < start + old_capacity:
		return -1
	# Slots that would disappear must be empty.
	for removed: int in range(start + new_capacity, start + old_capacity):
		if _slots[removed] != null:
			return -1
	if index >= start + old_capacity:
		return index + new_capacity - old_capacity
	return index


## Grows or shrinks a container slot's range of bag slots to capacity, at its
## end. Shrinking only drops empty slots (checked by the caller).
func _resize_range(container_index: int, capacity: int) -> void:
	var old_capacity := _get_capacity(_containers[container_index])
	var end := _get_range_start(container_index) + old_capacity
	if capacity > old_capacity:
		for _step: int in capacity - old_capacity:
			_slots.insert(end, null)
	else:
		for _step: int in old_capacity - capacity:
			end -= 1
			_slots.remove_at(end)


## Returns the index of a container slot's first bag slot.
func _get_range_start(container_index: int) -> int:
	var start := base_slot_count
	for before: int in container_index:
		start += _get_capacity(_containers[before])
	return start


func _get_capacity(container: ItemData) -> int:
	return container.get_bag_slots() if container != null else 0


func _get_container_capacity() -> int:
	var total: int = 0
	for container: ItemData in _containers:
		total += _get_capacity(container)
	return total


func _has_slot(index: int) -> bool:
	return index >= 0 and index < _slots.size()


func _has_container_slot(container_index: int) -> bool:
	return container_index >= 0 and container_index < CONTAINER_SLOT_COUNT
