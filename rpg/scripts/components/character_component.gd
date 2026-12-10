class_name CharacterComponent
extends Node
## Base for components that act on a GridCharacter (ElevationView,
## InteractorComponent, later movement and AI components).
##
## The character is supplied through the character export, never searched for
## (Documentation/Architecture.md → "Components"). Without one the component
## warns once and switches its processing off. Subclasses that override
## _ready() call super() first, then return early if has_character() is false.

## The character this component acts on.
@export var character: GridCharacter


func _ready() -> void:
	if character != null:
		return
	push_warning("%s: no character set, doing nothing." % get_script().get_global_name())
	set_process(false)
	set_physics_process(false)


## Returns true if the component has a character to act on.
func has_character() -> bool:
	return character != null
