class_name RemoteCharacterComponent
extends CharacterComponent
## Component: shows what another player's character only shows, as their game
## reports it (PlayerReplicator): the action it plays (a jump, a crouch) and
## whether its weapons are out.
##
## Where the character is, which way it faces and how it walks or rolls is
## netfox's job, not this component's (RollbackMovementComponent,
## Documentation/Netcode.md). An action here is only shown: it doesn't hold
## the character still, the player's own input does.
##
## A pose is a small Array (capture() makes one, apply() shows one), checked on
## arrival because it comes from the network.

## Pose fields, in order.
enum Field {
	## The action playing, or "" for none.
	ACTION,
	IS_ARMED,
}

## Optional: takes the weapons out and puts them away as reported.
@export var look: EquipmentLook

## True once a pose has been shown. The first one only shows how the
## character already was, so its weapons appear with no draw.
var _has_shown_pose: bool = false


## Returns a pose of a character: the action it plays and whether its weapons
## are out (from look, if given).
static func capture(source: GridCharacter, source_look: EquipmentLook) -> Array:
	var is_armed: bool = source_look != null and source_look.is_armed()
	return [String(source.action), is_armed]


## Returns true if a value from the network is a pose apply() can show: the
## right fields, and no action or a real one.
static func is_pose(value: Variant) -> bool:
	if not value is Array:
		return false
	var pose: Array = value
	if pose.size() != Field.size():
		return false
	if not pose[Field.ACTION] is String or not pose[Field.IS_ARMED] is bool:
		return false
	var action := StringName(pose[Field.ACTION])
	return (
			action.is_empty()
			or (CharacterSheet.ANIMATIONS.has(action) and not action in GridCharacter.LOCOMOTION)
	)


## Shows a pose from capture(). Ignores one that is_pose() turns down. An
## action is held until a pose without it arrives.
func apply(pose: Array) -> void:
	if not has_character() or not is_pose(pose):
		return
	var action := StringName(pose[Field.ACTION])
	if action.is_empty():
		character.stop_action()
	elif character.action != action:
		character.play_action(action, true)
	if look != null:
		look.set_armed(pose[Field.IS_ARMED], not _has_shown_pose)
	_has_shown_pose = true
