class_name PauseMenu
extends CanvasLayer
## The pause menu: Esc pauses the game and shows Resume, Multiplayer,
## Settings and Quit. Settings swaps the buttons' box for a SettingsPanel
## (language), Multiplayer for a MultiplayerPanel (host, join, leave; only
## shown when the level gives the menu a NetworkSession), and Back or Esc
## swaps it back; Esc on the buttons resumes. Quit closes the game.
##
## Pausing doesn't pause a networked game: the network nodes keep running,
## and other players keep moving behind the menu.
##
## Esc opens it only when nothing else used the key (_unhandled_input), so a
## screen that closes on Esc (the inventory) closes first. While it's open it
## takes every key in _input except menu navigation and typing into a text
## field, so the game's own keys (I, C, F, Tab…) do nothing behind it; it
## must come after the game's nodes in the scene tree to see keys first. Mouse clicks are blocked by its
## full-screen backdrop.
##
## Each box has a fixed size, set in the scene: windows never resize
## (Items.md → "Windows never resize"). Opening and closing it play a soft
## two-note sound.

## Sounds of opening and closing (Sounds ids).
const OPEN_SOUND: StringName = &"ui_menu_open"
const CLOSE_SOUND: StringName = &"ui_menu_close"
## Keys that still reach the menu's buttons and dropdown while it's open.
const NAVIGATION_ACTIONS: Array[StringName] = [
	&"ui_up",
	&"ui_down",
	&"ui_left",
	&"ui_right",
	&"ui_accept",
	&"ui_select",
]

## The level's network session, for the multiplayer box. Without one the
## Multiplayer button is hidden.
@export var network: NetworkSession

## Whether the tree was paused before the menu opened, to put it back.
var _was_paused: bool = false

@onready var _root: Control = %Root
@onready var _buttons: Control = %Buttons
@onready var _settings: SettingsPanel = %Settings
@onready var _multiplayer_panel: MultiplayerPanel = %Multiplayer
@onready var _resume_button: Button = %ResumeButton
@onready var _multiplayer_button: Button = %MultiplayerButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	# Keeps reading keys and working its buttons while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.hide()
	_resume_button.pressed.connect(close)
	_settings_button.pressed.connect(_show_settings)
	_quit_button.pressed.connect(_on_quit_button_pressed)
	_settings.closed.connect(_show_buttons)
	_multiplayer_button.visible = network != null
	_multiplayer_panel.session = network
	_multiplayer_button.pressed.connect(_show_multiplayer)
	_multiplayer_panel.closed.connect(_show_buttons)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null:
		return
	if _is_escape_press(key):
		_go_back()
		get_viewport().set_input_as_handled()
	elif not _is_navigation(key) and not _is_typing():
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and _is_escape_press(key) and not is_open():
		open()
		get_viewport().set_input_as_handled()


## Returns true while the menu is shown.
func is_open() -> bool:
	return _root.visible


## Pauses the game and shows the menu's buttons.
func open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	_root.show()
	_show_buttons()
	Sounds.play_ui(OPEN_SOUND)


## Hides the menu and lets the game run again (unless it was paused before).
func close() -> void:
	_root.hide()
	Sounds.play_ui(CLOSE_SOUND)
	get_tree().paused = _was_paused


## Esc: from the settings or multiplayer box back to the buttons, from the
## buttons back to the game.
func _go_back() -> void:
	if _settings.visible or _multiplayer_panel.visible:
		_show_buttons()
	else:
		close()


func _show_buttons() -> void:
	_settings.hide()
	_multiplayer_panel.hide()
	_buttons.show()
	_resume_button.grab_focus()


func _show_settings() -> void:
	_buttons.hide()
	_settings.show()
	_settings.focus_first()


func _show_multiplayer() -> void:
	_buttons.hide()
	_multiplayer_panel.show()
	_multiplayer_panel.focus_first()


## Returns true for a fresh Esc press (not a held key repeating).
func _is_escape_press(event: InputEventKey) -> bool:
	return event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE


## Returns true while a text field has keyboard focus, so keys type into it.
func _is_typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


func _is_navigation(event: InputEventKey) -> bool:
	for action: StringName in NAVIGATION_ACTIONS:
		if event.is_action(action):
			return true
	return false


func _on_quit_button_pressed() -> void:
	get_tree().quit()
