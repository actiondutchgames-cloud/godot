class_name InteractorComponent
extends CharacterComponent
## Component: lets a character use interactables (InteractableComponent) near it.
##
## Every frame it picks the closest enabled interactable whose area is within
## reach of the character's feet and on the same level: that is the focus.
## Whatever drives the character (player input, AI) calls interact() to use it.
## The focus is exposed so a prompt can be shown over it. character (from
## CharacterComponent) is the character that interacts.

## Emitted when the focused interactable changes. null when nothing is in reach.
signal focus_changed(new_focus: InteractableComponent)

## The key that interacts, as shown in prompts and hints ("F  Open"). Key
## names aren't localized. TODO: read it from the input map once there is one.
const KEY_NAME: String = "F"

## How far from an interactable's area the feet may be, in pixels.
@export var reach: float = 20.0

## The interactable interact() would use, or null.
var focus: InteractableComponent = null

## Instance id of focus, 0 for none. Compared instead of focus itself because
## a focus that was freed (an item just picked up) compares equal to null, so
## the change to "nothing in reach" would be missed and its prompt would stay.
var _focus_id: int = 0


func _process(_delta: float) -> void:
	var best := _find_closest()
	var best_id: int = best.get_instance_id() if best != null else 0
	if best_id == _focus_id:
		return
	_focus_id = best_id
	focus = best
	focus_changed.emit(focus)


## Uses the focused interactable. Returns false if there was none.
func interact() -> bool:
	if not is_instance_valid(focus):
		return false
	focus.interact(character)
	return true


## Returns the closest usable interactable in reach, or null.
func _find_closest() -> InteractableComponent:
	# TODO: scans every interactable each frame, which is fine for a room. A
	# level with hundreds would want a spatial lookup (an Area2D or a cell grid).
	var feet := character.get_global_feet_position()
	var best: InteractableComponent = null
	var best_distance: float = reach
	for node: Node in get_tree().get_nodes_in_group(InteractableComponent.GROUP):
		var interactable := node as InteractableComponent
		if interactable == null or not interactable.is_enabled:
			continue
		if interactable.level != character.level:
			continue
		var distance := ShapeUtils.distance_to_rect(feet, interactable.get_global_area())
		if distance <= best_distance:
			best = interactable
			best_distance = distance
	return best
