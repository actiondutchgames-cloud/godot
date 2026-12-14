class_name TargetableComponent
extends Node
## Component: makes its entity something a player can target with a right
## click and auto attack (AutoAttackComponent): where it can be clicked, where
## it stands, how wide it is on the ground, and its health.
##
## Joins the GROUP group so a click can find it (pick_at()). Hits go to its
## health (take_hit()); its marker (optional) shows the player's selection
## and its health. Documentation/Combat.md.

## Group every targetable joins.
const GROUP: StringName = &"targetables"

## The entity: its position is where it's drawn from, like a character's
## (a fixed height above where it stands, see ground_offset).
@export var body: Node2D
## Its health. Without one it can be targeted but hits do nothing.
@export var health: HealthComponent
## Optional: shows the selection ring and a health bar.
@export var marker: TargetMarker
## From body's position to the point it stands on, in pixels.
@export var ground_offset := Vector2(0.0, 14.0)
## Half its width on the ground, in pixels: attack ranges reach its edge,
## not its middle.
@export var radius: float = 4.0
## Where a click picks it, relative to body's position, in pixels.
@export var click_area := Rect2(-10.0, -30.0, 20.0, 44.0)


func _ready() -> void:
	add_to_group(GROUP)
	if body == null:
		push_warning("TargetableComponent: no body set, it can't be targeted.")
		return
	if health != null and marker != null:
		health.changed.connect(_on_health_changed)


## Returns the targetable whose click_area holds a point (global
## coordinates), the one in front if several do, or null. Looks at every
## targetable: fine for a click, never call it every frame.
static func pick_at(tree: SceneTree, point: Vector2) -> TargetableComponent:
	var picked: TargetableComponent = null
	for node: Node in tree.get_nodes_in_group(GROUP):
		var targetable := node as TargetableComponent
		if targetable == null or not targetable.contains_point(point):
			continue
		if picked == null or targetable.body.global_position.y > picked.body.global_position.y:
			picked = targetable
	return picked


## Returns true if it can be targeted: it has a body in the tree and it isn't
## out of health.
func can_be_targeted() -> bool:
	return (
			body != null and is_inside_tree() and not is_queued_for_deletion()
			and (health == null or health.is_alive())
	)


## Returns the point it stands on, in global coordinates.
func get_global_ground_position() -> Vector2:
	return body.global_position + ground_offset


## Returns the middle of where it can be clicked, in global coordinates:
## where a hit is shown (AttackView).
func get_global_hit_point() -> Vector2:
	return body.global_position + click_area.get_center()


## Returns the distance from a point on the ground (global coordinates) to
## its edge (0 when inside it).
func distance_from(point: Vector2) -> float:
	return maxf(point.distance_to(get_global_ground_position()) - radius, 0.0)


## Returns true if a global point is in its click_area.
func contains_point(point: Vector2) -> bool:
	return body != null and click_area.has_point(point - body.global_position)


## A hit of damage lands on it. Only in the game that decides (offline, or
## the host). Returns the damage taken.
func take_hit(damage: int) -> int:
	return health.take_damage(damage) if health != null else 0


## Shows a hit the host decided (CombatReplicator): damage taken, and the
## health left after it.
func show_hit(damage: int, health_left: int) -> void:
	if health != null:
		health.show_hit(damage, health_left)


## Shows or hides the selection ring (the local player's target).
func set_selected(is_selected: bool) -> void:
	if marker != null:
		marker.set_selected(is_selected)


## Shows how far the local player's attacks reach (reach pixels from its
## edge, 0 hides it), and whether the player is within it.
func show_range(reach: float, is_in_range: bool) -> void:
	if marker != null:
		marker.set_range(reach + radius if reach > 0.0 else 0.0, is_in_range)


func _on_health_changed(_health: int, _max_health: int) -> void:
	marker.set_fraction(health.get_fraction())
