class_name InteractableComponent
extends Node
## Component: makes its entity something a character can interact with
## (press F next to a door, a gate, later an NPC or a chest).
##
## It only says "something was used, and by whom" (interacted). What that does
## is up to the entity, which connects interacted to its other components, such
## as an OpenableComponent. Characters find interactables through an
## InteractorComponent, which looks them up by the GROUP group.
##
## In multiplayer the host decides what using something that's part of the
## shared world does (is_shared: a door, an item on the ground). On the other
## games is_remote is on: interact() only asks (interact_requested), and the
## host's answer changes the entity. Things each player uses on their own,
## like talking to an NPC, aren't shared and always work right away.

## Emitted when a character uses this.
signal interacted(actor: GridCharacter)
## Emitted instead of interacted while is_remote: a character here wants to
## use it, but another game (the multiplayer host) decides what happens.
signal interact_requested(actor: GridCharacter)
## Emitted when prompt changes, so anything showing it can update.
signal prompt_changed(new_prompt: StringName)

## Every InteractableComponent is in this group while it's in the tree.
const GROUP: StringName = &"interactables"

## The entity in the world. area is in its parent's space.
@export var target: Node2D
## Localization key of the short text shown next to the interact key, e.g.
## &"ui.prompt.open" ("Open"). Whatever shows it localizes it. Empty shows no
## prompt at all, while it can still be used (an NPC mid-conversation, whose
## speech bubble shows its own hint).
@export var prompt: StringName = &"ui.prompt.use":
	set(value):
		if value == prompt:
			return
		prompt = value
		prompt_changed.emit(prompt)
## Height level the interactable stands on. Only characters on the same level
## can use it.
@export var level: int = 0
## Turn off to ignore interactions (for example while a door is locked).
@export var is_enabled: bool = true
## Extra pixels to lift the prompt above where it's normally shown, for
## things taller than a door's frame or an item, like a character's head.
@export var prompt_lift: float = 0.0
## Whether using it changes the world everyone shares (a door, an item on the
## ground), so that in multiplayer the host decides. Off for things each
## player uses on their own.
@export var is_shared: bool = true

## True while another game (the multiplayer host) decides what using this
## does: interact() emits interact_requested instead of interacted. Only set
## on shared interactables.
var is_remote: bool = false

## The ground area that counts as "the interactable", in the target's parent
## space: characters must have their feet within reach of it. A zero-size rect
## is a single point. The entity sets it when it's placed.
var area: Rect2 = Rect2()


func _enter_tree() -> void:
	add_to_group(GROUP)


## Returns area in global coordinates.
func get_global_area() -> Rect2:
	return NodeUtils.get_parent_transform(target) * area


## Uses this interactable, or asks to while is_remote. Does nothing while it
## isn't enabled.
func interact(actor: GridCharacter) -> void:
	if not is_enabled:
		return
	if is_remote:
		interact_requested.emit(actor)
	else:
		interacted.emit(actor)
