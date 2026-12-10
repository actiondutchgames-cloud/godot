class_name NodeUtils
extends RefCounted
## Static helpers for working with nodes, shared by components, the world and
## UI.
##
## Not instanced: call the functions on the class, e.g.
## NodeUtils.find_child_of_type(entity, InventoryComponent).


## Returns the first direct child of parent that is an instance of type (a
## script with a class_name, or a built-in class), or null.
static func find_child_of_type(parent: Node, type: Variant) -> Node:
	if parent == null:
		return null
	for child: Node in parent.get_children():
		if is_instance_of(child, type):
			return child
	return null


## Removes and frees every child of parent. They leave the tree at once, so a
## container's layout doesn't count them while they wait to be freed.
static func free_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## Returns the transform from a node's parent space to global space: identity
## if the node has no CanvasItem parent.
static func get_parent_transform(node: Node) -> Transform2D:
	if node == null:
		return Transform2D.IDENTITY
	var parent := node.get_parent() as CanvasItem
	if parent == null:
		return Transform2D.IDENTITY
	return parent.get_global_transform()
