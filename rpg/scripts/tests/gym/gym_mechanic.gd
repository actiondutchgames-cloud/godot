class_name GymMechanic
extends Node
## Base for one mechanic in the Gym.
##
## To add a mechanic: write a script in scripts/tests/gym/mechanics/ that
## extends GymMechanic, add it as a child of the Gym's Mechanics node, override
## setup() (call super first) and get_help(). To turn a mechanic off, remove
## its node or set its Process Mode to Disabled.

## Set by setup(). Null until the Gym is ready.
var context: GymContext


## Called once by the Gym after the map and player are ready.
func setup(new_context: GymContext) -> void:
	context = new_context


## Returns one line for the Gym's help panel, e.g. "G: grid overlay".
## Returns an empty string to show nothing.
func get_help() -> String:
	return ""
