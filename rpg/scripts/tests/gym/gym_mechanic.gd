class_name GymMechanic
extends Node
## Base for one mechanic in the Gym.
##
## To add a mechanic: write a script in scripts/tests/gym/mechanics/ that
## extends GymMechanic, add it as a child of the Gym's Mechanics node, override
## setup() (call super first) and get_help(). To turn a mechanic off, remove
## its node or set its Process Mode to Disabled. For keys, read them in
## _unhandled_input() with _get_pressed_key(). Debug actions don't get keys:
## they go in the cheat menu (add_cheats()).

## Set by setup(). Null until the Gym is ready.
var context: GymContext


## Called once by the Gym after the map and player are ready.
func setup(new_context: GymContext) -> void:
	context = new_context


## Returns one line for the Gym's help panel in the player's language, e.g.
## "G: grid overlay" (LocalizationDB.localize() a key from data/localization/
## gym.csv). Asked again when the language changes. Returns an empty string to
## show nothing.
func get_help() -> String:
	return ""


## Called once after setup() in the editor and debug builds, with the cheat
## menu (` key): add this mechanic's debug actions to it as buttons
## (menu.add_button(), add_toggle(), add_hold_button()). Never called in a
## release build, so nothing here may be needed to play.
func add_cheats(_menu: CheatMenu) -> void:
	pass


## Returns the key a fresh key press is for (not a held key repeating), or
## KEY_NONE for anything else, and always before setup().
func _get_pressed_key(event: InputEvent) -> Key:
	var key := event as InputEventKey
	if context == null or key == null or not key.pressed or key.echo:
		return KEY_NONE
	return key.physical_keycode
