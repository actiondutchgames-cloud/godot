extends GymMechanic
## The player's HUD (2026-12-14): the player frame in the top-left corner
## (portrait, name, health and mana; PlayerFrame) and the hotbar along the
## bottom (Hotbar). Skills are dragged onto the hotbar from the skill book
## (K, the Inventory mechanic) and used by clicking them or pressing the
## slot's key: 1–9, 0, - and = (HOTBAR_KEYS, physical keys, so the same
## row on any keyboard layout; each slot shows its key in that layout).
## Using a skill plays its sound (SkillData.use_sound) at the player; what
## it does is not designed yet (Documentation/Skills.md).
##
## The portrait is redrawn whenever the player's look changes
## (EquipmentLook.look_changed), so putting on a hat shows at once. The HUD
## keeps working while the Gym is paused behind a window, so skills can be
## dragged from the book to the hotbar.

const PlayerFrameScene: PackedScene = preload("res://scenes/ui/player_frame.tscn")
const HotbarScene: PackedScene = preload("res://scenes/ui/hotbar.tscn")
## Above the Gym's own UI (layer 2), below the windows and their dim (10).
const HUD_LAYER: int = 5
## The key of each hotbar slot, left to right (physical keycodes).
const HOTBAR_KEYS: Array[Key] = [
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6,
	KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL,
]
## DisplayServer.get_name() of a game run without a window.
const HEADLESS_DISPLAY: String = "headless"

var _frame: PlayerFrame
var _hotbar: Hotbar


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _frame != null:
		_show_name()


func setup(new_context: GymContext) -> void:
	super(new_context)
	# The hotbar takes drops from the skill book while the Gym is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	layer.layer = HUD_LAYER
	add_child(layer)
	var area := SafeArea.new()
	area.name = "SafeArea"
	layer.add_child(area)
	_frame = PlayerFrameScene.instantiate() as PlayerFrame
	area.add_child(_frame)
	_frame.show_for(context.stats)
	_show_name()
	_update_portrait()
	if context.equipment_look != null:
		context.equipment_look.look_changed.connect(_update_portrait)
	if context.hotbar == null:
		push_warning("Gym Hud: the player has no HotbarComponent, no hotbar.")
		return
	_hotbar = HotbarScene.instantiate() as Hotbar
	area.add_child(_hotbar)
	_hotbar.show_for(context.hotbar)
	_hotbar.set_key_labels(_get_key_labels())
	context.hotbar.used.connect(_on_hotbar_used)


func _unhandled_input(event: InputEvent) -> void:
	if _hotbar == null:
		return
	var index := HOTBAR_KEYS.find(_get_pressed_key(event))
	if index < 0:
		return
	context.hotbar.use(index)
	get_viewport().set_input_as_handled()


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.hud")


func _show_name() -> void:
	_frame.set_character_name(LocalizationDB.localize(context.character_name_key))


## Returns each hotbar key's label in the player's keyboard layout: the
## character printed on it ("1", "-"), or its name for any other key.
func _get_key_labels() -> Array[String]:
	var labels: Array[String] = []
	# A headless game (tests, a dedicated host) has no keyboard layout to ask.
	var has_layout := DisplayServer.get_name() != HEADLESS_DISPLAY
	for key: Key in HOTBAR_KEYS:
		var label := DisplayServer.keyboard_get_label_from_physical(key) if has_layout else key
		var is_printable := label >= KEY_SPACE and label <= KEY_ASCIITILDE
		labels.append(String.chr(label) if is_printable else OS.get_keycode_string(label))
	return labels


func _on_hotbar_used(skill: SkillData) -> void:
	if not skill.use_sound.is_empty():
		Sounds.play_at(skill.use_sound, context.player.global_position)


func _update_portrait() -> void:
	_frame.set_portrait(CharacterSheet.get_portrait(context.player.sprite))
