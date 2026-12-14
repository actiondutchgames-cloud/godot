class_name SkillSlot
extends Control
## One square showing a skill's icon: in the skill book (SkillScreen) and on
## the hotbar (Hotbar). Looks like an item slot (UiStyle). Hovering asks for a
## tooltip (hover_started); a skill can be dragged from it onto a hotbar slot.
##
## The slot changes nothing itself. A drop asks can_accept and reports
## skill_dropped; a left click reports clicked; a hotbar slot dragged and let
## go anywhere that doesn't take it reports dragged_off (the hotbar clears
## it). Whoever owns the slot changes the data, which updates the slot.

## Emitted on the slot a skill was dropped on. source is where it came from.
signal skill_dropped(source: SkillSlot, target: SkillSlot)
## Emitted when a left click is let go on the slot while it holds a skill
## (not after a drag).
signal clicked(slot: SkillSlot)
## Emitted when a drag from this slot ends without landing anywhere.
signal dragged_off(slot: SkillSlot)
## Emitted when the mouse comes onto the slot, and when it leaves (or a drag
## starts), for the owner's tooltip.
signal hover_started(slot: SkillSlot)
signal hover_ended(slot: SkillSlot)

enum Kind {
	## A skill in the skill book: can be dragged, takes no drops.
	BOOK,
	## A hotbar slot: dragged, dropped on, clicked to use.
	HOTBAR,
}

## Sound of picking a skill up to drag it (Sounds id), the same as an item's.
const LIFT_SOUND: StringName = ItemSlot.LIFT_SOUND
## How long a click lights the slot up, in seconds.
const FLASH_TIME: float = 0.15
const COLOR_FLASH := Color(1.0, 0.95, 0.7, 0.35)
## The key label in the top-left corner (hotbar slots): size, colour and gap.
const KEY_FONT_SIZE: int = 11
const COLOR_KEY := UiStyle.COLOR_TEXT_PALE
const KEY_MARGIN := Vector2(4.0, 3.0)

var kind: Kind = Kind.BOOK
## The hotbar slot's index, or the book entry's position on its page.
var index: int = 0
var skill: SkillData = null:
	set(value):
		skill = value
		queue_redraw()
## The key that uses this slot, shown small in its corner ("1"). Empty: none.
var key_text: String = "":
	set(value):
		key_text = value
		queue_redraw()
## Returns whether a dragged slot's skill may be dropped here:
## func(source: SkillSlot, target: SkillSlot) -> bool.
var can_accept: Callable = func(_source: SkillSlot, _target: SkillSlot) -> bool: return true

var _is_hovered: bool = false
var _is_dragging: bool = false
## Seconds left of the click flash.
var _flash_left: float = 0.0


func _init() -> void:
	custom_minimum_size = UiStyle.SLOT_SIZE
	mouse_filter = MOUSE_FILTER_STOP
	set_process(false)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


## Fades the click flash out. Only runs while it shows.
func _process(delta: float) -> void:
	_flash_left -= delta
	if _flash_left <= 0.0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	UiStyle.draw_slot_frame(
			self, box, UiStyle.COLOR_SLOT_BACKGROUND,
			UiStyle.COLOR_SLOT_BORDER_HOVER if _is_hovered else UiStyle.COLOR_SLOT_BORDER)
	if skill != null:
		UiStyle.draw_slot_icon(self, box, skill.icon)
	if not key_text.is_empty():
		var font := get_theme_default_font()
		var baseline := KEY_MARGIN + Vector2(0.0, font.get_ascent(KEY_FONT_SIZE))
		draw_string(font, baseline, key_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				KEY_FONT_SIZE, COLOR_KEY)
	if _flash_left > 0.0:
		var flash := COLOR_FLASH
		flash.a *= _flash_left / FLASH_TIME
		draw_rect(box.grow(-UiStyle.SLOT_BORDER_WIDTH), flash)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _is_dragging:
		_is_dragging = false
		if not get_viewport().gui_is_drag_successful():
			dragged_off.emit(self)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if (
			click == null or click.pressed or skill == null
			or click.button_index != MOUSE_BUTTON_LEFT
	):
		return
	clicked.emit(self)


## Lights the slot up briefly, e.g. when its skill is used.
func flash() -> void:
	_flash_left = FLASH_TIME
	set_process(true)
	queue_redraw()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if skill == null or skill.icon == null:
		return null
	set_drag_preview(UiStyle.make_drag_preview(skill.icon))
	_is_dragging = true
	hover_ended.emit(self)
	Sounds.play_ui(LIFT_SOUND)
	return self


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var source := data as SkillSlot
	if kind != Kind.HOTBAR or source == null:
		return false
	# Dropped back where it came from: taken, so the drag doesn't count as
	# dragged off (which would clear the slot); the hotbar keeps it.
	return source == self or can_accept.call(source, self)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	skill_dropped.emit(data as SkillSlot, self)


func _on_mouse_entered() -> void:
	_is_hovered = true
	queue_redraw()
	hover_started.emit(self)


func _on_mouse_exited() -> void:
	_is_hovered = false
	queue_redraw()
	hover_ended.emit(self)
