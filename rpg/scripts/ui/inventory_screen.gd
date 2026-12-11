class_name InventoryScreen
extends ItemScreen
## The inventory window (I): the bag's base slots, a search box that greys out
## items that don't match, a sort button, the bag slot for a container, and
## the character's money. A container in the bag slot adds its slots in a box
## that pops out to the right of the window and grows with the container, so
## the window itself never resizes (ItemScreen).
##
## The character's equipment and stats are on CharacterScreen; this screen
## still knows the equipment, for right-click equipping and comparisons.

## Placeholder look. TODO: UI art is still TBD (ArtStyle.md).
const COLOR_BOX_TITLE := UiStyle.COLOR_TEXT_PALE
const FONT_SIZE_BOX_TITLE: int = 14
## Gap between the window and a box that pops out of it, in pixels.
const POP_OUT_GAP: float = 6.0
## Localization keys. The container slot's label when empty; the money
## ({amount}); the search box's placeholder. TODO: one currency for now;
## names are open.
const CONTAINER_SLOT_KEY: StringName = &"ui.inventory.container_slot"
const CURRENCY_KEY: StringName = &"ui.inventory.currency"
const SEARCH_KEY: StringName = &"ui.inventory.search"

## Bag slots on screen, by bag index: the base slots in the window, then the
## container's slots in the pop-out box.
var _bag_slots: Array[ItemSlot] = []
var _container_slots: Array[ItemSlot] = []
## The pop-out box listing a container's slots, and its title and grid.
var _extra_box: PanelContainer
var _extra_title: Label
var _extra_grid: GridContainer

@onready var _bag_panel: PanelContainer = %Bag
@onready var _grid: GridContainer = %Grid
@onready var _search: LineEdit = %Search
@onready var _sort: Button = %Sort
@onready var _bag_slot_holder: Container = %BagSlotHolder
@onready var _currency: Label = %Currency


func _ready() -> void:
	super()
	for index: int in InventoryComponent.CONTAINER_SLOT_COUNT:
		var slot := _make_slot(ItemSlot.Kind.CONTAINER, index, CONTAINER_SLOT_KEY)
		_bag_slot_holder.add_child(slot)
		_container_slots.append(slot)
	_build_extra_box()
	_search.text_changed.connect(_on_search_changed)
	_sort.pressed.connect(_on_sort_pressed)
	_window.item_rect_changed.connect(_place_extra_box)
	resized.connect(_place_extra_box)


func _connect_components() -> void:
	_inventory.changed.connect(_on_inventory_changed)
	_inventory.layout_changed.connect(_on_inventory_layout_changed)
	_equipment.changed.connect(_on_equipment_changed)
	if _bag_slots.has(_hovered_slot):
		_hide_tooltip()
	_sync_bag_slots()


func _disconnect_components() -> void:
	_inventory.changed.disconnect(_on_inventory_changed)
	_inventory.layout_changed.disconnect(_on_inventory_layout_changed)
	_equipment.changed.disconnect(_on_equipment_changed)


func _refresh() -> void:
	for slot: ItemSlot in _bag_slots:
		_update_bag_slot(slot)
	for slot: ItemSlot in _container_slots:
		_update_slot(slot)
	_currency.text = LocalizationDB.localize_format(CURRENCY_KEY, {"amount": _inventory.currency})
	_refresh_extra_box()


func _update_text() -> void:
	_search.placeholder_text = LocalizationDB.localize(SEARCH_KEY)
	super()


## Adds or removes bag slots on screen to match the bag's size (which changes
## with the container). Base slots go in the window, the rest in the pop-out
## box. Existing slots are kept.
func _sync_bag_slots() -> void:
	var count := _inventory.get_slot_count()
	while _bag_slots.size() > count:
		var slot: ItemSlot = _bag_slots.pop_back()
		if slot == _hovered_slot:
			_hide_tooltip()
		slot.queue_free()
	while _bag_slots.size() < count:
		var index := _bag_slots.size()
		var slot := _make_slot(ItemSlot.Kind.INVENTORY, index, &"")
		var grid := _grid if index < _inventory.base_slot_count else _extra_grid
		grid.add_child(slot)
		_bag_slots.append(slot)


## Shows a bag slot's item, greyed out if a search is on and doesn't match.
func _update_bag_slot(slot: ItemSlot) -> void:
	_update_slot(slot)
	slot.is_dimmed = slot.item != null and not _matches_search(slot.item)


## Returns true if the item's name in the player's language matches the
## search text (or there's none).
func _matches_search(item: ItemData) -> bool:
	var query := _search.text.strip_edges()
	return query.is_empty() or item.get_display_name().containsn(query)


## Builds the pop-out box for a container's slots: its name, then a grid like
## the bag's. Hidden while the bag slot is empty.
func _build_extra_box() -> void:
	_extra_box = PanelContainer.new()
	_extra_box.add_theme_stylebox_override(&"panel", _bag_panel.get_theme_stylebox(&"panel"))
	var column := VBoxContainer.new()
	_extra_title = UiStyle.make_label("", COLOR_BOX_TITLE, FONT_SIZE_BOX_TITLE)
	_extra_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extra_grid = GridContainer.new()
	_extra_grid.columns = _grid.columns
	column.add_child(_extra_title)
	column.add_child(_extra_grid)
	_extra_box.add_child(column)
	_extra_box.hide()
	# Above the window, below the tooltips.
	add_child(_extra_box)
	move_child(_extra_box, _tooltips.get_index())


## Shows the pop-out box while a container is in the bag slot, titled with
## its name in its rarity's colour.
func _refresh_extra_box() -> void:
	var container := _inventory.get_container(0)
	_extra_box.visible = container != null
	if container == null:
		return
	_extra_title.text = container.get_display_name()
	_extra_title.add_theme_color_override(&"font_color", Rarity.COLORS[container.rarity])
	# After the box's new size has been worked out.
	_place_extra_box.call_deferred()


## Puts the pop-out box just right of the window, with its top row of slots
## level with the bag's top row (owner, 2026-12-11), kept on screen. It grows
## downward with the container's size.
func _place_extra_box() -> void:
	if not _extra_box.visible:
		return
	_extra_box.reset_size()
	var top_left := Vector2(
			_window.get_global_rect().end.x + POP_OUT_GAP,
			_grid.get_global_rect().position.y - _get_extra_grid_offset())
	_extra_box.global_position = ShapeUtils.keep_inside(
			top_left, _extra_box.size, get_global_rect())


## How far the pop-out box's grid sits below the box's top edge. Worked out
## from the parts' sizes, so it's right before the box has been laid out.
func _get_extra_grid_offset() -> float:
	var column := _extra_grid.get_parent() as VBoxContainer
	return (_extra_box.get_theme_stylebox(&"panel").get_margin(SIDE_TOP)
			+ _extra_title.get_combined_minimum_size().y
			+ column.get_theme_constant(&"separation"))


func _on_search_changed(_text: String) -> void:
	for slot: ItemSlot in _bag_slots:
		_update_bag_slot(slot)


func _on_sort_pressed() -> void:
	_inventory.sort_items()
	_refresh_tooltip()


func _on_inventory_changed(index: int) -> void:
	if index < _bag_slots.size():
		_update_bag_slot(_bag_slots[index])


func _on_inventory_layout_changed() -> void:
	_sync_bag_slots()
	_refresh()
	_refresh_tooltip()


## A worn item changed, so a bag item's comparison may have too.
func _on_equipment_changed(_slot: EquipmentComponent.Slot) -> void:
	_refresh_tooltip()
