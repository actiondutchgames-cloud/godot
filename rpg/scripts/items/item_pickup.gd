class_name ItemPickup
extends Node2D
## An item lying on the ground that a character can pick up with F. Its
## prompt is the action ("Pick up"); whatever shows the prompt can read the
## item itself to show its tooltip.
##
## One scene for every item: the item itself is data (item, an ItemData). The
## root wires its components together: Interactable (InteractableComponent)
## lets a character use it, Collectible (CollectibleComponent) puts the item in
## their inventory, and then the pickup removes itself.
##
## Like a character, the node's position is where it sorts in a y-sorted world,
## ground_offset above the point on the ground where the item lies. Place it
## at a cell's centre minus 14 px in y to lie in the middle of that cell. It
## only works on the floor for now (Interactable's level, default 0, isn't
## drawn raised).

## Shadow under the item. Placeholder look.
const SHADOW_COLOR := Color(0.14, 0.14, 0.24, 0.35)
const SHADOW_SIZE := Vector2(6.0, 2.5)
## Prompts (localization keys): the action, and the one shown for a moment
## when the bag is full.
const PICK_UP_PROMPT: StringName = &"ui.prompt.pick_up"
const FULL_PROMPT: StringName = &"ui.prompt.bag_full"
const FULL_PROMPT_SECONDS: float = 1.5

@export var item: ItemData
## Pixels from the node's position down to the ground point. 14 matches
## characters (GridCharacter.feet_offset), so the item sorts like one standing
## on the same spot.
@export var ground_offset: float = 14.0
## Half the size of the square around the ground point that counts as the item
## for reaching it, in pixels.
@export var pickup_half_size: float = 8.0
@export var interactable: InteractableComponent
@export var collectible: CollectibleComponent
@export var icon_sprite: Sprite2D

## Counts the times the bag was full, so only the latest "Bag is full" timer
## puts the prompt back.
var _full_prompt_count: int = 0


func _ready() -> void:
	if item == null:
		push_warning("ItemPickup %s: no item set, removing it." % name)
		queue_free()
		return
	icon_sprite.texture = item.icon
	# The icon stands on the ground point, lifted a pixel so its outline shows.
	icon_sprite.position = Vector2(0.0, ground_offset - _icon_half_height() - 1.0)
	collectible.item = item
	interactable.target = self
	interactable.prompt = PICK_UP_PROMPT
	var ground := position + Vector2(0.0, ground_offset)
	interactable.area = Rect2(ground, Vector2.ZERO).grow(pickup_half_size)
	interactable.interacted.connect(collectible.collect)
	collectible.collected.connect(_on_collectible_collected)
	collectible.collect_failed.connect(_on_collectible_collect_failed)


func _draw() -> void:
	draw_set_transform(Vector2(0.0, ground_offset), 0.0, SHADOW_SIZE)
	draw_circle(Vector2.ZERO, 1.0, SHADOW_COLOR)


func _icon_half_height() -> float:
	if item.icon == null:
		return 0.0
	return item.icon.get_height() * 0.5


func _on_collectible_collected(_actor: GridCharacter) -> void:
	interactable.is_enabled = false
	queue_free()


func _on_collectible_collect_failed(_actor: GridCharacter) -> void:
	interactable.prompt = FULL_PROMPT
	_full_prompt_count += 1
	# A connection (not await) so nothing runs if the pickup is freed first.
	var timer := get_tree().create_timer(FULL_PROMPT_SECONDS)
	timer.timeout.connect(_on_full_prompt_timeout.bind(_full_prompt_count))


## Puts the pick-up prompt back, unless the bag was found full again since
## (then that later timer does it).
func _on_full_prompt_timeout(count: int) -> void:
	if count == _full_prompt_count:
		interactable.prompt = PICK_UP_PROMPT
