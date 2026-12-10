class_name InteractorComponent
extends Node
## Component: lets a character use interactables (InteractableComponent) near it.
##
## Every frame it picks the closest enabled interactable whose area is within
## reach of the character's feet and on the same level: that is the focus.
## Whatever drives the character (player input, AI) calls interact() to use it.
## The focus is exposed so a prompt can be shown over it.

## Emitted when the focused interactable changes. null when nothing is in reach.
signal focus_changed(new_focus: InteractableComponent)

## The character that interacts.
@export var character: GridCharacter
## How far from an interactable's area the feet may be, in pixels.
@export var reach: float = 20.0

## The interactable interact() would use, or null.
var focus: InteractableComponent = null

## Instance id of focus, 0 for none. Compared instead of focus itself because
## a focus that was freed (an item just picked up) compares equal to null, so
## the change to "nothing in reach" would be missed and its prompt would stay.
var _focus_id: int = 0


func _ready() -> void:
	if character == null:
		push_warning("InteractorComponent: no character set, doing nothing.")
		set_process(false)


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
	var feet := _get_global_feet()
	var best: InteractableComponent = null
	var best_distance: float = reach
	for node: Node in get_tree().get_nodes_in_group(InteractableComponent.GROUP):
		var interactable := node as InteractableComponent
		if interactable == null or not interactable.is_enabled:
			continue
		if interactable.level != character.level:
			continue
		var distance := _distance_to_rect(feet, interactable.get_global_area())
		if distance <= best_distance:
			best = interactable
			best_distance = distance
	return best


func _get_global_feet() -> Vector2:
	var parent := character.get_parent() as CanvasItem
	var feet := character.get_feet_position()
	return parent.get_global_transform() * feet if parent != null else feet


## Returns how far a point is from a rect: 0 inside it.
func _distance_to_rect(point: Vector2, rect: Rect2) -> float:
	var closest := point.clamp(rect.position, rect.end)
	return point.distance_to(closest)
