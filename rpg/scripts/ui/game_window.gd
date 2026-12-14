class_name GameWindow
extends Control
## Base for the game's windows: the inventory and character screens
## (ItemScreen) and the skill book (SkillScreen). Holds what every window
## does the same way:
##
## - It plays its own sound when it opens and closes (open_sound,
##   close_sound, set in the window's scene).
## - It can be dragged around the screen by its background (owner,
##   2026-12-11); it stays fully on screen, and the window being dragged comes
##   to the front.
## - Text set from code follows the language: when it changes, the window
##   calls _update_text(). Fixed labels are LocalizedLabels and update
##   themselves.
##
## Standing UI rule (owner, 2026-12-11): a window never resizes. New
## information goes in a box outside the window, or in room already reserved
## inside it (a scroll list, a fixed-size area, pages).
##
## The scene needs a %Window panel: the window itself, inside this
## full-screen control.

## Sounds of the window opening and closing (Sounds ids), set in each
## window's scene.
@export var open_sound: StringName = &""
@export var close_sound: StringName = &""

## Where the mouse grabbed the window, relative to its top-left corner.
var _grab_offset: Vector2
var _is_dragging_window: bool = false

@onready var _window: Control = %Window


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	_window.gui_input.connect(_on_window_gui_input)
	# Keeps a dragged window on screen when the game window shrinks.
	resized.connect(_keep_window_on_screen)
	# A window closed mid-drag never gets the button release.
	visibility_changed.connect(_stop_window_drag)
	_update_text()


func _notification(what: int) -> void:
	# Also sent when entering the tree, before the nodes below are ready.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_text()


## Override: shows text set from code in the player's language. Called on
## ready and when the language changes.
func _update_text() -> void:
	pass


func _on_visibility_changed() -> void:
	var sound: StringName = open_sound if visible else close_sound
	if not sound.is_empty():
		Sounds.play_ui(sound)


func _stop_window_drag() -> void:
	_is_dragging_window = false


func _keep_window_on_screen() -> void:
	_move_window_to(_window.global_position)


## Drags the window while the left button is held on its background. Slots,
## buttons and inner panels take their own clicks, so this only starts on the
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
