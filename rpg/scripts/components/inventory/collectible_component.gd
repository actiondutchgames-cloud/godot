class_name CollectibleComponent
extends Node
## Component: lets a character pick up an item, putting it in their inventory
## (the InventoryComponent among the character's children).
##
## It doesn't decide when: the entity calls collect(), usually when its
## InteractableComponent is used, and removes itself on collected.

## Emitted when the item went into the actor's inventory.
signal collected(actor: GridCharacter)
## Emitted when it couldn't: the actor has no inventory, or it's full.
signal collect_failed(actor: GridCharacter)

## The item picked up.
@export var item: ItemData


## Puts the item in the actor's inventory. Returns false if it didn't fit.
func collect(actor: GridCharacter) -> bool:
	var inventory := InventoryComponent.find_on(actor)
	if item == null or inventory == null or not inventory.add(item):
		collect_failed.emit(actor)
		return false
	collected.emit(actor)
	return true
