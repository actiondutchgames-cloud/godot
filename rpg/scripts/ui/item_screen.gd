class_name ItemScreen
extends Control
## Base for screens that show item slots: InventoryScreen (I) and
## CharacterScreen (C). Holds the character's inventory, equipment and stats,
## makes slots, shows item tooltips, and moves items between any two slots.
## Both screens act on the same components, so items can be dragged from one
## screen to the other.
##
## Standing UI rule (owner, 2026-12-11): a window never resizes. New
## information goes in a box outside the window, or in room already reserved
## inside it (a scroll list, a fixed-size area).
##
## The window can be dragged around the screen by its background (owner,
## 2026-12-11); it stays fully on screen, and the screen being dragged comes
## to the front.
##
## Subclasses lay out their slots, connect to the signals they care about in
## _connect_components() / _disconnect_components(), and update their slots
## in _refresh(). The scene needs a %Window panel and a full-screen
## %Tooltips control.
##
## Sounds: the screen's own when it opens and closes (open_sound,
## close_sound), and one for every item moved: put on, taken off, or just
## placed in another slot (owner, 2026-12-13).
##
## Text: fixed labels are LocalizedLabels and update themselves; when the
## language changes the screen calls _update_text(), which refreshes the
## slots and the open tooltip. Subclasses add any other text they set from
## code there.

## Localization keys of the tooltip hints.
const EQUIP_HINT_KEY: StringName = &"ui.item.equip_hint"
const UNEQUIP_HINT_KEY: StringName = &"ui.item.unequip_hint"
const BOTH_HANDS_HINT_KEY: StringName = &"ui.item.both_hands_hint"
## Sounds (Sounds ids) of an item put on, taken off, or moved between slots.
const EQUIP_SOUND: StringName = &"ui_equip"
const UNEQUIP_SOUND: StringName = &"ui_unequip"
const PLACE_SOUND: StringName = &"ui_item_place"

## Sounds of the screen opening and closing (Sounds ids), set in each
## screen's scene.
@export var open_sound: StringName = &""
@export var close_sound: StringName = &""

var _inventory: InventoryComponent = null
var _equipment: EquipmentComponent = null
var _stats: StatsComponent = null
## The slot whose tooltip is shown, or null.
var _hovered_slot: ItemSlot = null
var _tooltip: ItemTooltipGroup
## Where the mouse grabbed the window, relative to its top-left corner.
var _grab_offset: Vector2
var _is_dragging_window: bool = false

@onready var _window: Control = %Window
@onready var _tooltips: Control = %Tooltips


func _ready() -> void:
	_tooltip = ItemTooltipGroup.new()
	_tooltip.hide()
	_tooltips.add_child(_tooltip)
	visibility_changed.connect(_hide_tooltip)
	visibility_changed.connect(_on_visibility_changed)
	_window.gui_input.connect(_on_window_gui_input)
	# Keeps a dragged window on screen when the game window shrinks.
	resized.connect(_keep_window_on_screen)
	# A screen closed mid-drag never gets the button release.
	visibility_changed.connect(_stop_window_drag)
	_update_text()


func _notification(what: int) -> void:
	# Also sent when entering the tree, before the nodes below are ready.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_text()


## Shows the screen for a character's bag, equipment and stats.
func show_for(
		inventory: InventoryComponent,
		equipment: EquipmentComponent,
		stats: StatsComponent,
) -> void:
	if inventory != _inventory or equipment != _equipment or stats != _stats:
		if _inventory != null:
			_disconnect_components()
		_inventory = inventory
		_equipment = equipment
		_stats = stats
		_tooltip.stats = stats
		_connect_components()
	_refresh()
	show()


## Override: connect to the components' signals.
func _connect_components() -> void:
	pass


## Override: disconnect what _connect_components() connected.
func _disconnect_components() -> void:
	pass


## Override: show what the components hold now.
func _refresh() -> void:
	pass


## Shows text set from code in the player's language. Called on ready and
## when the language changes. Overrides call super().
func _update_text() -> void:
	if _inventory == null:
		return
	_refresh()
	_refresh_tooltip()


## Returns a new slot wired to this screen. label_key: shown when it's empty.
func _make_slot(kind: ItemSlot.Kind, index: int, label_key: StringName) -> ItemSlot:
	var slot := ItemSlot.new()
	slot.kind = kind
	slot.index = index
	slot.label_key = label_key
	slot.can_accept = _can_move
	slot.item_dropped.connect(_move)
	slot.quick_used.connect(_on_slot_quick_used)
	slot.hover_started.connect(_show_tooltip)
	slot.hover_ended.connect(_on_slot_hover_ended)
	return slot


## Shows the item a slot holds now.
func _update_slot(slot: ItemSlot) -> void:
	slot.item = _item_in(slot)


## Returns the item a slot holds (not the possibly stale one it shows). Null
## before show_for().
func _item_in(slot: ItemSlot) -> ItemData:
	if _inventory == null:
		return null
	match slot.kind:
		ItemSlot.Kind.CONTAINER:
			return _inventory.get_container(slot.index)
		ItemSlot.Kind.EQUIPMENT:
			return _equipment.get_item(_equipment_slot_of(slot))
	return _inventory.get_item(slot.index)


## Shows the tooltip for a slot's item, beside the slot. A bag item that can
## be worn is compared with what's worn in its slot.
func _show_tooltip(slot: ItemSlot) -> void:
	_hovered_slot = slot
	var item := _item_in(slot)
	if item == null:
		_tooltip.hide()
		return
	var replaced: ItemData = null
	var hint_key := &""
	if slot.kind != ItemSlot.Kind.INVENTORY:
		hint_key = UNEQUIP_HINT_KEY
	elif item.is_container():
		hint_key = EQUIP_HINT_KEY
	elif item.is_equippable():
		# An off-hand item while a two-handed weapon is worn can't be put on.
		if _equipment.find_slot_for(item) < 0:
			hint_key = BOTH_HANDS_HINT_KEY
		else:
			hint_key = EQUIP_HINT_KEY
			replaced = _equipment.get_replaced_by(item)
	_tooltip.show_items(item, replaced, LocalizationDB.localize(hint_key))
	_tooltip.place_beside(slot.get_global_rect(), _tooltips.get_global_rect())


func _hide_tooltip() -> void:
	_hovered_slot = null
	if _tooltip != null:
		_tooltip.hide()


## Shows the hovered slot's tooltip again after items moved.
func _refresh_tooltip() -> void:
	if _hovered_slot != null and visible:
		_show_tooltip(_hovered_slot)


## Returns true if the slot may hold the item (anything fits a bag slot).
func _fits(slot: ItemSlot, item: ItemData) -> bool:
	if slot.kind == ItemSlot.Kind.INVENTORY:
		return true
	return _equipment.can_hold(_equipment_slot_of(slot), item)


## Returns true if source's item can move to target, with target's item (if
## any) going back to source. A two-handed weapon going into the main hand
## also needs room in the bag for the off-hand item it takes off.
func _can_move(source: ItemSlot, target: ItemSlot) -> bool:
	if _is_container_move(source, target):
		return _can_move_container(source, target)
	if not (_fits(target, _item_in(source)) and _fits(source, _item_in(target))):
		return false
	if _get_displaced(source, target) == null:
		return true
	# The bag slot the weapon leaves gets what the main hand held; if that's
	# nothing, the off-hand item can go there.
	var bag_slot := source if source.kind == ItemSlot.Kind.INVENTORY else target
	var other := target if bag_slot == source else source
	return _inventory.get_first_empty() >= 0 or _item_in(other) == null


## Returns the off-hand item that swapping source and target would take off
## (a two-handed weapon going into the main hand), or null.
func _get_displaced(source: ItemSlot, target: ItemSlot) -> ItemData:
	var displaced := _get_cleared_by(target, _item_in(source))
	return displaced if displaced != null else _get_cleared_by(source, _item_in(target))


## Returns what has to come off for item to go in slot (EquipmentComponent.
## get_cleared_by()), or null. Bag slots never clear anything.
func _get_cleared_by(slot: ItemSlot, item: ItemData) -> ItemData:
	if slot.kind != ItemSlot.Kind.EQUIPMENT:
		return null
	return _equipment.get_cleared_by(_equipment_slot_of(slot), item)


## Returns true if either slot is a container slot. Those moves change the
## bag's layout, so the InventoryComponent does them as one step.
func _is_container_move(source: ItemSlot, target: ItemSlot) -> bool:
	return source.kind == ItemSlot.Kind.CONTAINER or target.kind == ItemSlot.Kind.CONTAINER


func _can_move_container(source: ItemSlot, target: ItemSlot) -> bool:
	if source.kind == target.kind:
		return true
	var bag_slot := source if source.kind == ItemSlot.Kind.INVENTORY else target
	var container_slot := source if source.kind == ItemSlot.Kind.CONTAINER else target
	if bag_slot.kind != ItemSlot.Kind.INVENTORY:
		return false
	return _inventory.can_swap_with_container(bag_slot.index, container_slot.index)


## Moves source's item to target and target's item to source.
func _move(source: ItemSlot, target: ItemSlot) -> void:
	if not _can_move(source, target):
		return
	if _is_container_move(source, target):
		_move_container(source, target)
	else:
		var displaced := _take_off_displaced(_get_displaced(source, target))
		var moving := _item_in(source)
		var replaced := _item_in(target)
		_put(source, null)
		_put(target, moving)
		_put(source, replaced)
		_store(displaced)
	_play_move_sound(source, target)
	_refresh_tooltip()


## Swaps two container slots, or a bag slot with a container slot
## (_can_move() already checked it's allowed).
func _move_container(source: ItemSlot, target: ItemSlot) -> void:
	if source.kind == target.kind:
		_inventory.swap_containers(source.index, target.index)
		return
	var bag_slot := source if source.kind == ItemSlot.Kind.INVENTORY else target
	var container_slot := source if source.kind == ItemSlot.Kind.CONTAINER else target
	_inventory.swap_with_container(bag_slot.index, container_slot.index)


func _put(slot: ItemSlot, item: ItemData) -> void:
	if slot.kind == ItemSlot.Kind.INVENTORY:
		_inventory.set_item(slot.index, item)
	else:
		_equipment.equip(_equipment_slot_of(slot), item)


## Returns the equipment slot an EQUIPMENT ItemSlot stands for.
func _equipment_slot_of(slot: ItemSlot) -> EquipmentComponent.Slot:
	return slot.index as EquipmentComponent.Slot


## Right-click / double-click: a bag item is worn (or a container put in the
## bag slot); a worn item or container goes back in the bag.
func _on_slot_quick_used(slot: ItemSlot) -> void:
	# The slot's picture can lag a frame behind the data; act on the data.
	var item := _item_in(slot)
	if item == null:
		return
	var is_moved: bool = false
	match slot.kind:
		ItemSlot.Kind.CONTAINER:
			is_moved = _inventory.take_out_container(slot.index)
		ItemSlot.Kind.EQUIPMENT:
			is_moved = _take_off(slot)
		_:
			if item.is_container():
				is_moved = _put_in_container_slot(slot.index)
			elif item.is_equippable():
				is_moved = _wear(slot.index, item)
	if is_moved:
		_play_quick_use_sound(slot, item)
	_refresh_tooltip()


## Moves a worn item to the first empty bag slot. Does nothing if the bag is
## full. Returns true if it moved.
func _take_off(slot: ItemSlot) -> bool:
	var free_index := _inventory.get_first_empty()
	if free_index < 0:
		return false
	_inventory.set_item(free_index, _equipment.unequip(_equipment_slot_of(slot)))
	return true


## Wears the item from bag slot index; whatever it replaces takes its place
## in the bag. A two-handed weapon also takes off the off-hand item, into the
## first free bag slot; with no room for it, nothing happens. Returns true if
## it was worn.
func _wear(index: int, item: ItemData) -> bool:
	var target := _equipment.find_slot_for(item)
	if target < 0:
		return false
	var slot := target as EquipmentComponent.Slot
	var displaced := _equipment.get_cleared_by(slot, item)
	if displaced != null and _inventory.get_first_empty() < 0 and _equipment.get_item(slot) != null:
		return false
	_take_off_displaced(displaced)
	var replaced := _equipment.equip(slot, item)
	_inventory.set_item(index, replaced)
	_store(displaced)
	return true


## Takes the off-hand item off if it's displaced (not null), and returns it.
func _take_off_displaced(displaced: ItemData) -> ItemData:
	if displaced != null:
		_equipment.unequip(EquipmentComponent.Slot.OFF_HAND)
	return displaced


## Puts an item in the first empty bag slot (callers check there is one).
## Does nothing for null.
func _store(item: ItemData) -> void:
	if item != null:
		_inventory.set_item(_inventory.get_first_empty(), item)


## Puts the container in a bag slot into the first empty container slot, or
## else swaps it with the first container that allows it.
func _put_in_container_slot(index: int) -> bool:
	var target := _inventory.get_first_empty_container()
	if target < 0 or not _inventory.can_swap_with_container(index, target):
		target = -1
		for container_index: int in InventoryComponent.CONTAINER_SLOT_COUNT:
			if _inventory.can_swap_with_container(index, container_index):
				target = container_index
				break
	return target >= 0 and _inventory.swap_with_container(index, target)


## Plays the sound of an item moved between two slots: put on if an
## equipment slot now holds something, taken off if one was emptied,
## otherwise placed.
func _play_move_sound(source: ItemSlot, target: ItemSlot) -> void:
	var worn_slot: ItemSlot = null
	if target.kind == ItemSlot.Kind.EQUIPMENT:
		worn_slot = target
	elif source.kind == ItemSlot.Kind.EQUIPMENT:
		worn_slot = source
	if worn_slot == null:
		Sounds.play_ui(PLACE_SOUND)
	else:
		Sounds.play_ui(EQUIP_SOUND if _item_in(worn_slot) != null else UNEQUIP_SOUND)


## Plays the sound of a quick use (right-click) of item in slot, once it has
## moved the item.
func _play_quick_use_sound(slot: ItemSlot, item: ItemData) -> void:
	if slot.kind == ItemSlot.Kind.EQUIPMENT:
		Sounds.play_ui(UNEQUIP_SOUND)
	elif slot.kind == ItemSlot.Kind.INVENTORY and item.is_equippable():
		Sounds.play_ui(EQUIP_SOUND)
	else:
		Sounds.play_ui(PLACE_SOUND)


func _on_visibility_changed() -> void:
	var sound: StringName = open_sound if visible else close_sound
	if not sound.is_empty():
		Sounds.play_ui(sound)


func _on_slot_hover_ended(slot: ItemSlot) -> void:
	if slot == _hovered_slot:
		_hide_tooltip()


func _stop_window_drag() -> void:
	_is_dragging_window = false


func _keep_window_on_screen() -> void:
	_move_window_to(_window.global_position)


## Drags the window while the left button is held on its background. Slots
## and inner panels take their own clicks, so this only starts on the
## window's frame, title and empty space.
func _on_window_gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging_window = button.pressed
		if button.pressed:
			_grab_offset = button.global_position - _window.global_position
			move_to_front()
		_window.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _is_dragging_window:
		_move_window_to(motion.global_position - _grab_offset)
		_window.accept_event()


## Moves the window's top-left corner to a point, kept fully on screen.
func _move_window_to(point: Vector2) -> void:
	_window.global_position = ShapeUtils.keep_inside(point, _window.size, get_global_rect())
