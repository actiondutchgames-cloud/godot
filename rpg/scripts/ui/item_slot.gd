class_name ItemSlot
extends Control
## One slot on an item screen (inventory or character): shows an item's icon, or a label when
## empty. Hovering asks the screen to show a tooltip (hover_started). Items
## can be dragged from one slot to another; right-click or
## double-click is the quick action (equip or take off).
##
## The slot doesn't change any items itself. It asks the screen whether a drop
## is allowed (can_accept) and tells it what happened (item_dropped,
## quick_used); the screen changes the inventory and equipment, which then
## update the slots.

## Emitted on the slot something was dropped on. source is where it came from.
signal item_dropped(source: ItemSlot, target: ItemSlot)
## Emitted on right-click or double-click while the slot holds an item.
signal quick_used(slot: ItemSlot)
## Emitted when the mouse comes onto the slot, and when it leaves (or a drag
## starts), so the screen can show and hide the item's tooltip.
signal hover_started(slot: ItemSlot)
signal hover_ended(slot: ItemSlot)

enum Kind {
	INVENTORY,
	EQUIPMENT,
	## One of the inventory's container slots (pouches, bags).
	CONTAINER,
}

## Sound of picking an item up to drag it (Sounds id).
const LIFT_SOUND: StringName = &"ui_item_lift"
## Placeholder look. TODO: UI art is still TBD (ArtStyle.md).
const BORDER_WIDTH: float = 2.0
const COLOR_BACKGROUND := Color("#1c1c30")
const COLOR_BORDER := Color("#4a4a6e")
const COLOR_BORDER_HOVER := UiStyle.COLOR_GOLD
const COLOR_LABEL := UiStyle.COLOR_TEXT_DIM
const LABEL_FONT_SIZE: int = 9
## Icons are drawn at this whole-number scale so pixels stay square.
const ICON_SCALE: int = 2
const SLOT_SIZE := Vector2(48.0, 48.0)
## How faint a dimmed slot's icon is (a search that doesn't match it).
const DIMMED_ALPHA: float = 0.25
## A blocked slot (the off hand while a two-handed weapon is worn): darker,
## with its label faded.
const COLOR_BACKGROUND_BLOCKED := Color("#121220")
const COLOR_BORDER_BLOCKED := Color("#2e2e48")
const BLOCKED_LABEL_ALPHA: float = 0.35

## Whether this is a bag slot, an equipment slot or a container slot.
var kind: Kind = Kind.INVENTORY
## Bag slot index, the EquipmentComponent.Slot, or the container slot index.
var index: int = 0
## Localization key of the text shown when the slot is empty, e.g.
## &"equip_slot.head". Empty for bag slots.
var label_key: StringName = &"":
	set(value):
		label_key = value
		_update_label()
## Returns whether a dragged slot's item may be dropped here:
## func(source: ItemSlot, target: ItemSlot) -> bool.
var can_accept: Callable = func(_source: ItemSlot, _target: ItemSlot) -> bool: return true
var item: ItemData = null:
	set(value):
		item = value
		queue_redraw()
## Greys the icon out, e.g. when a search doesn't match the item.
var is_dimmed: bool = false:
	set(value):
		if is_dimmed == value:
			return
		is_dimmed = value
		queue_redraw()

## Greys the slot out: it can't hold anything right now (the off hand while a
## two-handed weapon is worn). Drops are refused by can_accept, not by this.
var is_blocked: bool = false:
	set(value):
		if is_blocked == value:
			return
		is_blocked = value
		queue_redraw()

var _is_hovered: bool = false
## label_key in the player's language, worked out when the key or the
## language changes rather than on every draw.
var _label: String = ""


func _init() -> void:
	custom_minimum_size = SLOT_SIZE
	mouse_filter = MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, COLOR_BACKGROUND_BLOCKED if is_blocked else COLOR_BACKGROUND)
	var border_color := COLOR_BORDER_HOVER if _is_hovered else COLOR_BORDER
	if is_blocked:
		border_color = COLOR_BORDER_BLOCKED
	draw_rect(box.grow(-BORDER_WIDTH * 0.5), border_color, false, BORDER_WIDTH)
	if item != null and item.icon != null:
		var icon_size := item.icon.get_size() * ICON_SCALE
		var tint := Color(1.0, 1.0, 1.0, DIMMED_ALPHA if is_dimmed else 1.0)
		var icon_rect := Rect2(((size - icon_size) * 0.5).floor(), icon_size)
		draw_texture_rect(item.icon, icon_rect, false, tint)
		return
	if _label.is_empty():
		return
	var font := get_theme_default_font()
	var text_size := font.get_string_size(
			_label, HORIZONTAL_ALIGNMENT_CENTER, size.x, LABEL_FONT_SIZE
	)
	var baseline := Vector2(0.0, (size.y - text_size.y) * 0.5 + font.get_ascent(LABEL_FONT_SIZE))
	var label_color := COLOR_LABEL
	if is_blocked:
		label_color.a *= BLOCKED_LABEL_ALPHA
	draw_string(
			font, baseline, _label, HORIZONTAL_ALIGNMENT_CENTER, size.x, LABEL_FONT_SIZE,
			label_color
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_update_label()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or item == null:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT or click.double_click:
		quick_used.emit(self)
		accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null or item.icon == null:
		return null
	var preview := TextureRect.new()
	preview.texture = item.icon
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.size = item.icon.get_size() * ICON_SCALE
	preview.position = -preview.size * 0.5
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	hover_ended.emit(self)
	Sounds.play_ui(LIFT_SOUND)
	return self


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var source := data as ItemSlot
	return source != null and source != self and can_accept.call(source, self)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	item_dropped.emit(data as ItemSlot, self)


func _update_label() -> void:
	_label = LocalizationDB.localize(label_key)
	queue_redraw()


func _on_mouse_entered() -> void:
	_is_hovered = true
	queue_redraw()
	hover_started.emit(self)


func _on_mouse_exited() -> void:
	_is_hovered = false
	queue_redraw()
	hover_ended.emit(self)
