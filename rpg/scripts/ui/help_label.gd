class_name HelpLabel
extends Label
## A test scene's help text: the toggle_help input action (` by default, the
## key left of 1) hides or shows it. Its text is set by the scene's script.
##
## Reads the key in _unhandled_input, so a menu that takes keys (the pause
## menu) or a focused text field gets it first.

## The input action that hides or shows the help (Project Settings → Input Map).
const TOGGLE_ACTION: StringName = &"toggle_help"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		visible = not visible
		get_viewport().set_input_as_handled()
