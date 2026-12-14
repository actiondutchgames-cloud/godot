extends GymMechanic
## Cheat menu buttons (owner, 2026-12-14: no debug keys): give the player a
## random look, or reset it to the default.

const SECTION_KEY: StringName = &"gym.cheat.section.look"


func add_cheats(menu: CheatMenu) -> void:
	menu.add_button(SECTION_KEY, &"gym.cheat.random_look", _randomize)
	menu.add_button(SECTION_KEY, &"gym.cheat.reset_look", _reset)


func _randomize() -> void:
	context.options.randomize_appearance(context.appearance)
	context.rebake_player()


func _reset() -> void:
	context.appearance = context.default_appearance.duplicate()
	context.rebake_player()
