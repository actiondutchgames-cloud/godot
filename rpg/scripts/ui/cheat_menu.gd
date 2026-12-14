class_name CheatMenu
extends Control
## The cheat menu: a panel that slides out from the right edge of the screen
## with buttons for debug actions ("Play die animation", "Level up:
## Physical", "Next weather"). The ` key (the key left of 1) opens and closes
## it. Owner, 2026-12-14: debug actions go here instead of debug keys.
##
## Never in a shipped game: it only exists in the editor and in debug
## exports (is_allowed(), OS.is_debug_build()). Whoever adds it makes it
## only when is_allowed() is true, and as a second guard the menu frees
## itself in a release build (Documentation/Gym.md → "Cheat menu").
##
## The menu knows nothing about what its buttons do. Callers add them in
## sections: add_button() for a one-off action, add_toggle() for a switch
## that's on or off, add_hold_button() for something that lasts while the button
## is held. A section is made the first time its title is used, so two
## callers can share one ("View").
##
## It works while the game is paused behind a window and doesn't pause it,
## so a change shows at once. Slides with a tween; its size never changes
## (the list scrolls).

## The input action that opens and closes the menu (` by default; Project
## Settings → Input Map). In a release build, with no cheat menu, the help
## panel reads it instead (HelpLabel).
const TOGGLE_ACTION: StringName = &"toggle_cheat_menu"
## Sounds (Sounds ids) of the menu sliding out and back in.
const OPEN_SOUND: StringName = &"ui_cheat_open"
const CLOSE_SOUND: StringName = &"ui_cheat_close"
## Seconds the slide takes.
const SLIDE_TIME: float = 0.18
## Gap between the open panel and the screen's right edge, in pixels.
const EDGE_MARGIN: float = 8.0
const SECTION_FONT_SIZE: int = 13

var _sections: Dictionary[StringName, VBoxContainer] = {}
## Each on/off switch -> its text's localization key (a CheckButton can't be
## a LocalizedButton, so the menu keeps its text in the player's language).
var _toggles: Dictionary[CheckButton, StringName] = {}
var _tween: Tween = null
var _is_open: bool = false

@onready var _drawer: PanelContainer = %Drawer
@onready var _list: VBoxContainer = %List


## Returns true where the cheat menu may exist: the editor and debug builds.
static func is_allowed() -> bool:
	return OS.is_debug_build()


func _ready() -> void:
	if not is_allowed():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	resized.connect(_snap_drawer)
	_snap_drawer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for toggle: CheckButton in _toggles:
			toggle.text = LocalizationDB.localize(_toggles[toggle])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		toggle()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _is_open


## Slides the menu out, or back in if it's out.
func toggle() -> void:
	_is_open = not _is_open
	Sounds.play_ui(OPEN_SOUND if _is_open else CLOSE_SOUND)
	if _tween != null:
		_tween.kill()
	_drawer.show()
	_tween = create_tween()
	_tween.tween_property(_drawer, ^"position:x", _get_drawer_x(), SLIDE_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not _is_open:
		_tween.tween_callback(_drawer.hide)


## Adds a button that calls on_pressed() when clicked. key is its text's
## localization key; section_key the section title's.
func add_button(
		section_key: StringName, key: StringName, on_pressed: Callable
) -> LocalizedButton:
	var button := _make_button(section_key, key)
	button.pressed.connect(on_pressed)
	return button


## Adds an on/off switch. on_toggled(is_on) is called when it's clicked.
func add_toggle(
		section_key: StringName, key: StringName, is_on: bool, on_toggled: Callable
) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = LocalizationDB.localize(key)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.set_pressed_no_signal(is_on)
	toggle.toggled.connect(on_toggled)
	toggle.toggled.connect(_on_toggle_toggled)
	_get_section(section_key).add_child(toggle)
	_toggles[toggle] = key
	return toggle


## Adds a button that calls on_down() when pressed and on_up() when let go.
func add_hold_button(
		section_key: StringName, key: StringName, on_down: Callable, on_up: Callable
) -> LocalizedButton:
	var button := _make_button(section_key, key)
	button.button_down.connect(on_down)
	button.button_up.connect(on_up)
	return button


func _make_button(section_key: StringName, key: StringName) -> LocalizedButton:
	var button := LocalizedButton.new()
	button.key = key
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_get_section(section_key).add_child(button)
	return button


func _on_toggle_toggled(_is_on: bool) -> void:
	Sounds.play_ui(LocalizedButton.CLICK_SOUND)


## Returns the section titled by section_key, made at the end of the list
## the first time.
func _get_section(section_key: StringName) -> VBoxContainer:
	if _sections.has(section_key):
		return _sections[section_key]
	var section := VBoxContainer.new()
	section.name = String(section_key).validate_node_name()
	var title := UiStyle.make_localized_label(section_key, UiStyle.COLOR_GOLD, SECTION_FONT_SIZE)
	section.add_child(title)
	_list.add_child(section)
	_sections[section_key] = section
	return section


## Where the drawer's left edge goes: inside the right edge when open, just
## past it when closed.
func _get_drawer_x() -> float:
	if _is_open:
		return size.x - _drawer.size.x - EDGE_MARGIN
	return size.x


## Puts the drawer where it belongs without sliding (on a resize).
func _snap_drawer() -> void:
	if _tween != null:
		_tween.kill()
	_drawer.position.x = _get_drawer_x()
	_drawer.visible = _is_open
