class_name HelpLabel
extends Label
## A test scene's help text: the toggle_cheat_menu input action (` by default, the
## key left of 1) hides or shows it, unless reads_toggle_key is off (the Gym
## turns it off when its cheat menu takes that key, and shows a Help panel
## toggle in the menu instead). Its text is set by the scene's script.
##
## Reads the key in _unhandled_input, so a menu that takes keys (the pause
## menu) or a focused text field gets it first.

## The input action that hides or shows the help (Project Settings → Input Map).
const TOGGLE_ACTION: StringName = CheatMenu.TOGGLE_ACTION

## Whether the toggle_cheat_menu action hides or shows the help.
var reads_toggle_key: bool = true


func _unhandled_input(event: InputEvent) -> void:
	if reads_toggle_key and event.is_action_pressed(TOGGLE_ACTION):
		visible = not visible
		get_viewport().set_input_as_handled()
