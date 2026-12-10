class_name InventoryScreen
extends Control
## The inventory popup. Left: the character sheet, the character with their
## equipment slots around them (armour down the left, hands and accessories
## down the right, weapons underneath). Right: the bag, and the character's
## stats in sections under it.
##
## Call show_for() with the character's InventoryComponent, EquipmentComponent
## and StatsComponent; the screen then follows their changed signals. Moving
## items: drag between slots, or right-click / double-click to equip or take
## off. Hovering an item shows its tooltip, beside the item it would replace.
## What opens and closes the screen (a key, pausing) is up to the caller.

## Equipment slots down the left of the character, down the right, and
## underneath.
const LEFT_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.HEAD,
	EquipmentComponent.Slot.CHEST,
	EquipmentComponent.Slot.LEGS,
	EquipmentComponent.Slot.FEET,
]
const RIGHT_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.HANDS,
	EquipmentComponent.Slot.ACCESSORY_1,
	EquipmentComponent.Slot.ACCESSORY_2,
]
const BOTTOM_SLOTS: Array[EquipmentComponent.Slot] = [
	EquipmentComponent.Slot.MAIN_HAND,
	EquipmentComponent.Slot.OFF_HAND,
]
## Stat sections under the bag: a title and the stats listed in it.
## TODO: one section while there are only two placeholder stats.
const STAT_SECTIONS: Dictionary[String, Array] = {
	"Attributes": [Stats.Stat.PHYSICAL, Stats.Stat.MENTAL],
}
const EQUIP_HINT: String = "Right-click to equip"
const UNEQUIP_HINT: String = "Right-click to take off"
## Placeholder look for the stat sections.
const COLOR_SECTION_BACKGROUND := Color("#2b2b45")
const COLOR_SECTION_TITLE := Color("#c3c9d6")
const COLOR_STAT_NAME := Color("#eac45c")
const COLOR_STAT_VALUE := Color("#fdf6e3")
const FONT_SIZE_STATS: int = 15

var _inventory: InventoryComponent = null
var _equipment: EquipmentComponent = null
var _stats: StatsComponent = null
var _bag_slots: Array[ItemSlot] = []
var _equipment_slots: Dictionary[EquipmentComponent.Slot, ItemSlot] = {}
## The slot whose tooltip is shown, or null.
var _hovered_slot: ItemSlot = null
var _tooltip: ItemTooltipGroup

@onready var _left_slots: VBoxContainer = %LeftSlots
@onready var _right_slots: VBoxContainer = %RightSlots
@onready var _bottom_slots: HBoxContainer = %BottomSlots
@onready var _portrait: TextureRect = %Portrait
@onready var _grid: GridContainer = %Grid
@onready var _character_name: Label = %CharacterName
@onready var _stat_list: VBoxContainer = %StatList
@onready var _tooltips: Control = %Tooltips


func _ready() -> void:
	for slot: EquipmentComponent.Slot in LEFT_SLOTS:
		_left_slots.add_child(_make_equipment_slot(slot))
	for slot: EquipmentComponent.Slot in RIGHT_SLOTS:
		_right_slots.add_child(_make_equipment_slot(slot))
	for slot: EquipmentComponent.Slot in BOTTOM_SLOTS:
		_bottom_slots.add_child(_make_equipment_slot(slot))
	_tooltip = ItemTooltipGroup.new()
	_tooltip.hide()
	_tooltips.add_child(_tooltip)
	visibility_changed.connect(_hide_tooltip)


## Shows the screen for a character's bag, equipment and stats.
func show_for(
		inventory: InventoryComponent,
		equipment: EquipmentComponent,
		stats: StatsComponent,
) -> void:
	if inventory != _inventory:
		_connect_inventory(inventory)
	if equipment != _equipment:
		_connect_equipment(equipment)
	if stats != _stats:
		_connect_stats(stats)
	_refresh()
	show()


## Sets the picture of the character between the equipment slots.
func set_portrait(texture: Texture2D) -> void:
	_portrait.texture = texture


## Sets the name shown over the character.
func set_character_name(character_name: String) -> void:
	_character_name.text = character_name


func _connect_inventory(inventory: InventoryComponent) -> void:
	if _inventory != null:
		_inventory.changed.disconnect(_on_inventory_changed)
	_inventory = inventory
	_inventory.changed.connect(_on_inventory_changed)
	for slot: ItemSlot in _bag_slots:
		slot.queue_free()
	_bag_slots.clear()
	for index: int in _inventory.slot_count:
		var slot := _make_slot(ItemSlot.Kind.INVENTORY, index, "")
		_grid.add_child(slot)
		_bag_slots.append(slot)


func _connect_equipment(equipment: EquipmentComponent) -> void:
	if _equipment != null:
		_equipment.changed.disconnect(_on_equipment_changed)
	_equipment = equipment
	_equipment.changed.connect(_on_equipment_changed)


func _connect_stats(stats: StatsComponent) -> void:
	if _stats != null:
		_stats.changed.disconnect(_refresh_stats)
	_stats = stats
	_stats.changed.connect(_refresh_stats)


func _refresh_stats() -> void:
	for child: Node in _stat_list.get_children():
		_stat_list.remove_child(child)
		child.queue_free()
	if _stats == null:
		return
	for title: String in STAT_SECTIONS:
		_stat_list.add_child(_make_section_title(title))
		for stat: Stats.Stat in STAT_SECTIONS[title]:
			_stat_list.add_child(_make_stat_row(stat))


func _make_section_title(title: String) -> Control:
	var band := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_SECTION_BACKGROUND
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	band.add_theme_stylebox_override(&"panel", style)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override(&"font_color", COLOR_SECTION_TITLE)
	band.add_child(label)
	return band


## Returns one stat line: its name on the left, its total on the right, in
## green when equipment raises it and red when it lowers it.
func _make_stat_row(stat: Stats.Stat) -> Control:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = Stats.NAMES[stat]
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	name_label.add_theme_color_override(&"font_color", COLOR_STAT_NAME)
	name_label.add_theme_font_size_override(&"font_size", FONT_SIZE_STATS)
	var total := _stats.get_total(stat)
	var change := total - _stats.get_base(stat)
	var value_label := Label.new()
	value_label.text = str(total)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var value_color := COLOR_STAT_VALUE
	if change > 0:
		value_color = ItemTooltip.COLOR_GAIN
	elif change < 0:
		value_color = ItemTooltip.COLOR_LOSS
	value_label.add_theme_color_override(&"font_color", value_color)
	value_label.add_theme_font_size_override(&"font_size", FONT_SIZE_STATS)
	row.add_child(name_label)
	row.add_child(value_label)
	return row


func _make_equipment_slot(slot: EquipmentComponent.Slot) -> ItemSlot:
	var item_slot := _make_slot(ItemSlot.Kind.EQUIPMENT, slot, EquipmentComponent.SLOT_NAMES[slot])
	_equipment_slots[slot] = item_slot
	return item_slot


func _make_slot(kind: ItemSlot.Kind, index: int, label: String) -> ItemSlot:
	var slot := ItemSlot.new()
	slot.kind = kind
	slot.index = index
	slot.label = label
	slot.can_accept = _can_move
	slot.item_dropped.connect(_move)
	slot.quick_used.connect(_on_slot_quick_used)
	slot.hover_started.connect(_show_tooltip)
	slot.hover_ended.connect(_on_slot_hover_ended)
	return slot


func _refresh() -> void:
	for slot: ItemSlot in _bag_slots:
		slot.item = _inventory.get_item(slot.index)
	for equipment_slot: EquipmentComponent.Slot in _equipment_slots:
		var slot := _equipment_slots[equipment_slot]
		slot.item = _equipment.get_item(equipment_slot) if _equipment != null else null
	_refresh_stats()


## Shows the tooltip for a slot's item, beside the slot. A bag item that can
## be worn is compared with what's worn in its slot.
func _show_tooltip(slot: ItemSlot) -> void:
	_hovered_slot = slot
	var item := _item_in(slot)
	if item == null:
		_tooltip.hide()
		return
	var replaced: ItemData = null
	var hint := ""
	if slot.kind == ItemSlot.Kind.EQUIPMENT:
		hint = UNEQUIP_HINT
	elif item.is_equippable():
		hint = EQUIP_HINT
		var target := _equipment.find_slot_for(item)
		if target >= 0:
			replaced = _equipment.get_item(target as EquipmentComponent.Slot)
	_tooltip.show_items(item, replaced, hint)
	_tooltip.place_beside(slot.get_global_rect(), Rect2(Vector2.ZERO, _tooltips.size))


func _hide_tooltip() -> void:
	_hovered_slot = null
	if _tooltip != null:
		_tooltip.hide()


## Shows the hovered slot's tooltip again after items moved.
func _refresh_tooltip() -> void:
	if _hovered_slot != null and visible:
		_show_tooltip(_hovered_slot)


## Returns the item a slot holds in the inventory or equipment (not the
## possibly stale one it shows).
func _item_in(slot: ItemSlot) -> ItemData:
	if slot.kind == ItemSlot.Kind.INVENTORY:
		return _inventory.get_item(slot.index)
	return _equipment.get_item(slot.index as EquipmentComponent.Slot)


## Returns true if the slot may hold the item (anything fits a bag slot).
func _fits(slot: ItemSlot, item: ItemData) -> bool:
	if slot.kind == ItemSlot.Kind.INVENTORY:
		return true
	return _equipment.can_hold(slot.index as EquipmentComponent.Slot, item)


## Returns true if source's item can move to target, with target's item (if
## any) going back to source.
func _can_move(source: ItemSlot, target: ItemSlot) -> bool:
	return _fits(target, _item_in(source)) and _fits(source, _item_in(target))


## Moves source's item to target and target's item to source.
func _move(source: ItemSlot, target: ItemSlot) -> void:
	if not _can_move(source, target):
		return
	var moving := _item_in(source)
	var replaced := _item_in(target)
	_put(source, null)
	_put(target, moving)
	_put(source, replaced)
	_refresh_tooltip()


func _put(slot: ItemSlot, item: ItemData) -> void:
	if slot.kind == ItemSlot.Kind.INVENTORY:
		_inventory.set_item(slot.index, item)
	else:
		_equipment.equip(slot.index as EquipmentComponent.Slot, item)


func _on_slot_quick_used(slot: ItemSlot) -> void:
	if slot.kind == ItemSlot.Kind.EQUIPMENT:
		var free_index := _inventory.get_first_empty()
		if free_index >= 0:
			_move(slot, _bag_slots[free_index])
		return
	var target := _equipment.find_slot_for(_item_in(slot))
	if target >= 0:
		_move(slot, _equipment_slots[target as EquipmentComponent.Slot])


func _on_slot_hover_ended(slot: ItemSlot) -> void:
	if slot == _hovered_slot:
		_hide_tooltip()


func _on_inventory_changed(index: int) -> void:
	_bag_slots[index].item = _inventory.get_item(index)


func _on_equipment_changed(slot: EquipmentComponent.Slot) -> void:
	_equipment_slots[slot].item = _equipment.get_item(slot)
