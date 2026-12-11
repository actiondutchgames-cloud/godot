extends GymMechanic
## Tries the player's action animations: Space jump, H hit, hold V crouch,
## K die (again to get up), L climb (again to stop). They play in place; the
## player can't walk until an action ends. Documentation/Gym.md.

## Help line (localization key).
const HELP_KEY: StringName = &"gym.help.actions"
## Key -> the action it plays once.
const ONE_SHOT_KEYS: Dictionary[Key, StringName] = {
	KEY_SPACE: CharacterSheet.JUMP,
	KEY_H: CharacterSheet.HIT,
}
## Key -> the action it turns on, and off again.
const TOGGLE_KEYS: Dictionary[Key, StringName] = {
	KEY_K: CharacterSheet.DIE,
	KEY_L: CharacterSheet.CLIMB,
}
## Held to crouch.
const CROUCH_KEY: Key = KEY_V


func _unhandled_input(event: InputEvent) -> void:
	var player: GridCharacter = context.player if context != null else null
	if player == null:
		return
	var key_event := event as InputEventKey
	if key_event != null and key_event.physical_keycode == CROUCH_KEY and not key_event.echo:
		if key_event.pressed:
			player.play_action(CharacterSheet.CROUCH, true)
		elif player.action == CharacterSheet.CROUCH:
			player.stop_action()
		get_viewport().set_input_as_handled()
		return
	var key := _get_pressed_key(event)
	if ONE_SHOT_KEYS.has(key):
		player.play_action(ONE_SHOT_KEYS[key])
	elif TOGGLE_KEYS.has(key):
		if player.action == TOGGLE_KEYS[key]:
			player.stop_action()
		else:
			player.play_action(TOGGLE_KEYS[key], true)
	else:
		return
	get_viewport().set_input_as_handled()


func get_help() -> String:
	return LocalizationDB.localize(HELP_KEY)
