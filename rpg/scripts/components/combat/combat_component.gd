class_name CombatComponent
extends CharacterComponent
## Component: whether the character is engaged in combat.
##
## The character engages when it comes within engage_distance of one of its
## targets, and disengages once every target is further than
## disengage_distance (owner, 2026-12-12: walk up to a target to engage, back
## away to stop). The gap between the two keeps it from flickering at the
## edge. Distances are measured between positions, which for characters and
## world props is their sort point a fixed height above the feet, so it's the
## distance between where they stand.
##
## The level can also hold it engaged whatever the distance (hold()): in the
## Gym, while the player is locked onto a target and auto attacking
## (AutoAttackComponent), so the weapons stay out.
##
## Targets are added by the level (add_target()); in the Gym, the training
## dummy. EquipmentLook takes the weapons out while engaged.
## Documentation/Combat.md.

## Emitted when the character engages (true) or disengages (false).
signal engaged_changed(is_engaged: bool)

## Pixels from a target at which the character engages.
## TODO: placeholder (owner to tune); per-target distances may come later.
@export var engage_distance: float = 48.0
## Pixels every target must be beyond for the character to disengage. Larger
## than engage_distance.
@export var disengage_distance: float = 80.0

var _is_engaged: bool = false
## Engaged whatever the distance (hold()).
var _is_held: bool = false
var _targets: Array[Node2D] = []


func _ready() -> void:
	super()
	set_process(false)


func _process(_delta: float) -> void:
	if _is_held:
		return
	# TODO: checks every target each frame. Fine for a few; with many enemies
	# in a level, only look at those near the character (a spatial lookup).
	var nearest: float = INF
	for target: Node2D in _targets:
		nearest = minf(nearest, character.global_position.distance_to(target.global_position))
	if _is_engaged and nearest > disengage_distance:
		_set_engaged(false)
	elif not _is_engaged and nearest <= engage_distance:
		_set_engaged(true)


## Returns true while the character is engaged in combat.
func is_engaged() -> bool:
	return _is_engaged


## Keeps the character engaged whatever the distance to its targets (true),
## or lets the distances decide again (false).
func hold(is_held: bool) -> void:
	_is_held = is_held
	if is_held:
		_set_engaged(true)
	elif _targets.is_empty():
		_set_engaged(false)


## Adds something the character engages by walking up to it. Removed again
## when it leaves the tree.
func add_target(target: Node2D) -> void:
	if target in _targets:
		return
	_targets.append(target)
	var on_exit := remove_target.bind(target)
	if not target.tree_exiting.is_connected(on_exit):
		target.tree_exiting.connect(on_exit)
	set_process(has_character())


## Stops engaging with a target. With no targets left, the character
## disengages.
func remove_target(target: Node2D) -> void:
	_targets.erase(target)
	if _targets.is_empty():
		set_process(false)
		if not _is_held:
			_set_engaged(false)


func _set_engaged(is_now_engaged: bool) -> void:
	if is_now_engaged == _is_engaged:
		return
	_is_engaged = is_now_engaged
	engaged_changed.emit(_is_engaged)
