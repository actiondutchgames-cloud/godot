extends GymMechanic
## The player's windows. I or B opens and closes the inventory screen, C or
## Tab the character screen (owner, 2026-12-11: both keys work), K the skill
## book (2026-12-14). Esc closes them all. They can be open together, and
## items can be dragged from the inventory to the character screen and back;
## skills from the book to the hotbar (the Hud mechanic). The Gym is paused
## while any is open, so the player stands still. Esc is read in _input(),
## before the pause menu sees it, so Esc closes the windows first and only
## opens the pause menu when none are open.
##
## The item screens show the player's Inventory, Equipment and Stats
## components; the skill book their Skills. The name and the level line are
## placeholders. The character screen's picture follows the player's look,
## gear included (EquipmentLook).

const InventoryScreenScene: PackedScene = preload("res://scenes/ui/inventory_screen.tscn")
const CharacterScreenScene: PackedScene = preload("res://scenes/ui/character_screen.tscn")
const SkillScreenScene: PackedScene = preload("res://scenes/ui/skill_screen.tscn")
## Above the Gym's own UI.
const SCREEN_LAYER: int = 10
const DIM_COLOR := Color(0.0, 0.0, 0.0, 0.45)
const INVENTORY_KEYS: Array[Key] = [KEY_I, KEY_B]
## Tab also opens the character screen; it's read in _input().
const CHARACTER_KEYS: Array[Key] = [KEY_C]
const SKILL_KEY: Key = KEY_K

## Localization key of the line under the name: {level}.
const LEVEL_LINE_KEY: StringName = &"ui.character.level_line"

## TODO: placeholder until levels and classes reach the player.
@export var level: int = 1

var _dim: ColorRect
var _inventory_screen: InventoryScreen
var _character_screen: CharacterScreen
var _skill_screen: SkillScreen


## Tab is read here, before the screens see it, because Godot's UI would
## otherwise use it to move focus between buttons. Left alone while typing in
## a text box. Esc is read here too, so it closes the screens before the pause
## menu (which opens on an Esc nothing else used) sees it.
func _input(event: InputEvent) -> void:
	var key := _get_pressed_key(event)
	if key == KEY_TAB and not get_viewport().gui_get_focus_owner() is LineEdit:
		toggle_character()
		get_viewport().set_input_as_handled()
	elif key == KEY_ESCAPE and _is_any_open():
		close_all()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var key := _get_pressed_key(event)
	if key in INVENTORY_KEYS:
		toggle_inventory()
		get_viewport().set_input_as_handled()
	elif key in CHARACTER_KEYS:
		toggle_character()
		get_viewport().set_input_as_handled()
	elif key == SKILL_KEY:
		toggle_skills()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# The name and level line are set from here, so follow the language too.
	if (
			what == NOTIFICATION_TRANSLATION_CHANGED
			and _character_screen != null and _character_screen.visible
	):
		_show_character_lines()


func setup(new_context: GymContext) -> void:
	super(new_context)
	# Keeps reading keys, and keeps the screens working, while the Gym is
	# paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.name = "ScreenLayer"
	layer.layer = SCREEN_LAYER
	add_child(layer)
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = DIM_COLOR
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	layer.add_child(_dim)
	_character_screen = CharacterScreenScene.instantiate() as CharacterScreen
	_character_screen.visible = false
	layer.add_child(_character_screen)
	_inventory_screen = InventoryScreenScene.instantiate() as InventoryScreen
	_inventory_screen.visible = false
	layer.add_child(_inventory_screen)
	_skill_screen = SkillScreenScene.instantiate() as SkillScreen
	_skill_screen.visible = false
	layer.add_child(_skill_screen)
	if context.equipment_look != null:
		context.equipment_look.look_changed.connect(_on_look_changed)


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.inventory")


## Opens the inventory if it's closed, closes it if it's open.
func toggle_inventory() -> void:
	if _inventory_screen.visible:
		_inventory_screen.hide()
	else:
		_inventory_screen.show_for(context.inventory, context.equipment, context.stats)
	_update_pause()


## Opens the character screen if it's closed, closes it if it's open.
func toggle_character() -> void:
	if _character_screen.visible:
		_character_screen.hide()
	else:
		_show_character_lines()
		_character_screen.set_portrait(CharacterSheet.get_portrait(context.player.sprite))
		_character_screen.show_for(context.inventory, context.equipment, context.stats)
	_update_pause()


## Opens the skill book if it's closed, closes it if it's open. Does
## nothing if the player has no SkillsComponent.
func toggle_skills() -> void:
	if _skill_screen.visible:
		_skill_screen.hide()
	elif context.skills != null:
		_skill_screen.show_for(context.skills)
	_update_pause()


## Hides every window and unpauses the Gym.
func close_all() -> void:
	_inventory_screen.hide()
	_character_screen.hide()
	_skill_screen.hide()
	_update_pause()


func _is_any_open() -> bool:
	return _inventory_screen.visible or _character_screen.visible or _skill_screen.visible


## Dims and pauses the Gym while a window is open.
func _update_pause() -> void:
	var is_open := _is_any_open()
	_dim.visible = is_open
	get_tree().paused = is_open


## Shows the name and level line in the player's language.
func _show_character_lines() -> void:
	_character_screen.set_character_name(LocalizationDB.localize(context.character_name_key))
	_character_screen.set_level_line(
			LocalizationDB.localize_format(LEVEL_LINE_KEY, {"level": level}))


func _on_look_changed() -> void:
	if _character_screen.visible:
		_character_screen.set_portrait(CharacterSheet.get_portrait(context.player.sprite))
