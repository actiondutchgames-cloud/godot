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
##
## The icon bounces gently over its shadow, which shrinks a little while the
## icon is up. Every pickup starts at a random point of its bounce and takes
## a slightly different time per bounce, so a row of items doesn't move in
## step.
##
## Picked up, the icon shrinks away into the character who took it. When their
## bag is full it shakes from side to side and the prompt says
## "Inventory full" for a moment (show_full()). In multiplayer the host
## decides who gets it; play_taken() shows someone else taking it.
##
## Sounds: a pick-up sound when taken (on every game, where it lay), a dull
## bonk when the bag is full, and a quest item hums and twinkles softly while
## it lies there, so it can be found by ear (owner, 2026-12-13).

## Shadow under the item. Placeholder look.
const SHADOW_COLOR := Color(0.14, 0.14, 0.24, 0.35)
const SHADOW_SIZE := Vector2(6.0, 2.5)
## Prompts (localization keys): the action, and the one shown for a moment
## when the bag is full.
const PICK_UP_PROMPT: StringName = &"ui.prompt.pick_up"
const FULL_PROMPT: StringName = &"ui.prompt.inventory_full"
const FULL_PROMPT_SECONDS: float = 1.5
## Smallest the shadow gets at the top of a bounce, as a share of its size.
const SHADOW_MIN_SCALE: float = 0.75
## Where on the character the icon flies to when picked up, from their
## position (their sort point, around the middle of the body).
const COLLECT_TARGET_OFFSET := Vector2(0.0, -4.0)
## Sounds (Sounds ids): taken, bag full, and a quest item's loop.
const PICK_UP_SOUND: StringName = &"sfx_item_pickup"
const FULL_SOUND: StringName = &"sfx_item_bag_full"
const QUEST_ITEM_SOUND: StringName = &"sfx_quest_item_shimmer_loop"

@export var item: ItemData
## Pixels from the node's position down to the ground point. 14 matches
## characters (GridCharacter.feet_offset), so the item sorts like one standing
## on the same spot.
@export var ground_offset: float = 14.0
## Half the size of the square around the ground point that counts as the item
## for reaching it, in pixels.
@export var pickup_half_size: float = 8.0
@export_group("Bounce")
## How high the icon rises at the top of a bounce, in pixels. 0 turns it off.
@export var bounce_height: float = 2.0
## Seconds per bounce, before the random variation.
@export var bounce_seconds: float = 1.2
## How much each pickup's bounce time may differ from bounce_seconds, as a
## share: 0.15 picks between 85% and 115%.
@export_range(0.0, 0.5, 0.01) var bounce_variation: float = 0.15
@export_group("Feedback")
## Seconds the icon takes to shrink into the character who picked it up.
@export var collect_seconds: float = 0.25
## How far the icon shakes to each side when the bag is full, in pixels, and
## for how long.
@export var shake_distance: float = 3.0
@export var shake_seconds: float = 0.35
## Times the icon goes side to side during one shake.
@export var shake_count: int = 4
@export_group("")
@export var interactable: InteractableComponent
@export var collectible: CollectibleComponent
@export var icon_sprite: Sprite2D

## Counts the times the bag was full, so only the latest "Inventory full" timer
## puts the prompt back.
var _full_prompt_count: int = 0
## Where the icon rests (its bounce's lowest point).
var _icon_rest := Vector2.ZERO
## Seconds per bounce for this pickup, and how far through one it is (0-1).
var _bounce_seconds: float = 1.0
var _bounce_progress: float = 0.0
## How high the icon is drawn right now, in whole pixels.
var _lift: float = 0.0
## How far to the side the icon is shaken right now, in whole pixels.
var _shake: float = 0.0
var _shake_tween: Tween
## True once it's flying away (play_taken()), so it's never taken twice.
var _is_taken: bool = false
## A quest item's hum, or null for other items.
var _shimmer: AudioStreamPlayer2D = null


func _ready() -> void:
	if item == null:
		push_warning("ItemPickup %s: no item set, removing it." % name)
		queue_free()
		return
	icon_sprite.texture = item.icon
	# The icon stands on the ground point, lifted a pixel so its outline shows.
	_icon_rest = Vector2(0.0, ground_offset - _icon_half_height() - 1.0)
	icon_sprite.position = _icon_rest
	_bounce_seconds = bounce_seconds * randf_range(1.0 - bounce_variation, 1.0 + bounce_variation)
	_bounce_progress = randf()
	set_process(bounce_height > 0.0 and _bounce_seconds > 0.0)
	collectible.item = item
	interactable.target = self
	interactable.prompt = PICK_UP_PROMPT
	var ground := position + Vector2(0.0, ground_offset)
	interactable.area = Rect2(ground, Vector2.ZERO).grow(pickup_half_size)
	interactable.interacted.connect(collectible.collect)
	collectible.collected.connect(_on_collectible_collected)
	collectible.collect_failed.connect(_on_collectible_collect_failed)
	if item.is_quest_item():
		_start_shimmer()


func _process(delta: float) -> void:
	_bounce_progress = fposmod(_bounce_progress + delta / _bounce_seconds, 1.0)
	# A hop: up and down along half a sine, quick off the ground.
	var lift := roundf(bounce_height * sin(_bounce_progress * PI))
	if lift == _lift:
		return
	_lift = lift
	_place_icon()
	queue_redraw()


## Shows the item being taken by a character, without putting it in a bag,
## and removes the pickup: the icon flies into the actor (or just fades with
## no actor). For an item another game's player took.
func play_taken(actor: GridCharacter) -> void:
	if _is_taken:
		return
	_is_taken = true
	interactable.is_enabled = false
	_play_sound(PICK_UP_SOUND)
	if _shimmer != null:
		_shimmer.stop()
	set_process(false)
	if _shake_tween != null:
		_shake_tween.kill()
	# Drawn over everything while it flies, so it doesn't vanish behind the
	# character before it has shrunk.
	z_index += 1
	var start := icon_sprite.position
	var tween := create_tween()
	var flight := tween.tween_method(_fly_to.bind(actor, start), 0.0, 1.0, collect_seconds)
	flight.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## Shakes the icon and says "Inventory full" for a moment.
func show_full() -> void:
	_start_shake()
	_play_sound(FULL_SOUND)
	interactable.prompt = FULL_PROMPT
	_full_prompt_count += 1
	# A connection (not await) so nothing runs if the pickup is freed first.
	var timer := get_tree().create_timer(FULL_PROMPT_SECONDS)
	timer.timeout.connect(_on_full_prompt_timeout.bind(_full_prompt_count))


## Plays a sound where the item lies.
func _play_sound(id: StringName) -> void:
	Sounds.play_at(id, to_global(Vector2(0.0, ground_offset)))


## Starts a quest item's hum, from where it lies, at a random point of the
## loop so two quest items don't hum in step.
func _start_shimmer() -> void:
	_shimmer = Sounds.make_world_player(QUEST_ITEM_SOUND)
	if _shimmer.stream == null:
		_shimmer.free()
		_shimmer = null
		return
	_shimmer.position = Vector2(0.0, ground_offset)
	add_child(_shimmer)
	_shimmer.play(randf() * _shimmer.stream.get_length())


func _place_icon() -> void:
	icon_sprite.position = _icon_rest + Vector2(_shake, -_lift)


func _draw() -> void:
	var shrink: float = 1.0
	if bounce_height > 0.0:
		shrink = lerpf(1.0, SHADOW_MIN_SCALE, _lift / bounce_height)
	draw_set_transform(Vector2(0.0, ground_offset), 0.0, SHADOW_SIZE * shrink)
	draw_circle(Vector2.ZERO, 1.0, SHADOW_COLOR)


func _icon_half_height() -> float:
	if item.icon == null:
		return 0.0
	return item.icon.get_height() * 0.5


## One step of flying into the actor: weight 0 is where the icon started, 1 is
## the actor (wherever they are by then), shrunk to nothing.
func _fly_to(weight: float, actor: GridCharacter, start: Vector2) -> void:
	var target := start
	if actor != null and is_instance_valid(actor):
		target = to_local(actor.global_position) + COLLECT_TARGET_OFFSET
	icon_sprite.position = start.lerp(target, weight).round()
	icon_sprite.scale = Vector2.ONE * (1.0 - weight)
	_lift = 0.0
	modulate.a = 1.0 - weight * weight
	queue_redraw()


func _on_collectible_collected(actor: GridCharacter) -> void:
	play_taken(actor)


func _on_collectible_collect_failed(_actor: GridCharacter) -> void:
	show_full()


## Shakes the icon side to side, dying down, from the start each time.
func _start_shake() -> void:
	if _shake_tween != null:
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_method(_set_shake, 0.0, 1.0, shake_seconds)
	_shake_tween.tween_callback(_set_shake.bind(1.0))


## weight runs 0-1 over the shake; at 1 the icon is back in place.
func _set_shake(weight: float) -> void:
	var wave := sin(weight * TAU * shake_count) * (1.0 - weight)
	_shake = roundf(shake_distance * wave)
	_place_icon()


## Puts the pick-up prompt back, unless the bag was found full again since
## (then that later timer does it).
func _on_full_prompt_timeout(count: int) -> void:
	if count == _full_prompt_count:
		interactable.prompt = PICK_UP_PROMPT
