extends GymMechanic
## Tries the player's action animations from the cheat menu (owner,
## 2026-12-14: no debug keys): jump and hit play once; crouch lasts while
## its button is held; die and climb stay on until pressed again (get up,
## stop). They play in place; the player can't walk until an action ends.
## Documentation/Gym.md.

## The cheat menu section (localization key).
const SECTION_KEY: StringName = &"gym.cheat.section.animations"
## Button text key -> the action it plays once.
const ONE_SHOT_CHEATS: Dictionary[StringName, StringName] = {
	&"gym.cheat.jump": CharacterSheet.JUMP,
	&"gym.cheat.hit": CharacterSheet.HIT,
}
## Button text key -> the action it turns on, and off again.
const TOGGLE_CHEATS: Dictionary[StringName, StringName] = {
	&"gym.cheat.die": CharacterSheet.DIE,
	&"gym.cheat.climb": CharacterSheet.CLIMB,
}
const CROUCH_CHEAT_KEY: StringName = &"gym.cheat.crouch"


func add_cheats(menu: CheatMenu) -> void:
	for key: StringName in ONE_SHOT_CHEATS:
		menu.add_button(SECTION_KEY, key, _play.bind(ONE_SHOT_CHEATS[key]))
	menu.add_hold_button(
			SECTION_KEY, CROUCH_CHEAT_KEY, _play.bind(CharacterSheet.CROUCH, true), _stop_crouch)
	for key: StringName in TOGGLE_CHEATS:
		menu.add_button(SECTION_KEY, key, _toggle.bind(TOGGLE_CHEATS[key]))


func _play(action: StringName, is_held: bool = false) -> void:
	context.player.play_action(action, is_held)


## Plays a lasting action, or stops it if it's playing.
func _toggle(action: StringName) -> void:
	if context.player.action == action:
		context.player.stop_action()
	else:
		context.player.play_action(action, true)


func _stop_crouch() -> void:
	if context.player.action == CharacterSheet.CROUCH:
		context.player.stop_action()
