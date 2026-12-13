class_name PlayerNetInput
extends BaseNetInput
## A networked player's input for one netfox tick: steering, running, and
## whether they asked for a dodge roll. netfox sends it from the player's game
## to the host, which steps the player's character with it
## (RollbackMovementComponent); the player's own game steps it right away too
## (prediction).
##
## Made by PlayerReplicator on every player's character in every game, at the
## same node path. Only the player's own game gathers it (its multiplayer
## authority is that player); elsewhere it holds what netfox received.
## Documentation/Netcode.md.

## Input, recorded and sent by netfox each tick.
var move_direction: Vector2 = Vector2.ZERO
var is_running: bool = false
var wants_dodge: bool = false

## The character whose steering is read (move_direction and is_running, set by
## whatever controls it, and its dodge's request()).
var character: GridCharacter


## Returns true if a value from the network is usable steering.
static func is_valid_direction(value: Vector2) -> bool:
	return value.is_finite() and value.length() <= 1.001


## Reads the character's steering before netfox's ticks. A character that's
## paused (behind a menu) or playing an action is held still.
func _gather() -> void:
	if character == null:
		return
	var is_free: bool = character.can_process() and character.action.is_empty()
	var wants_roll: bool = character.dodge != null and character.dodge.take_request()
	move_direction = character.move_direction.limit_length(1.0) if is_free else Vector2.ZERO
	is_running = character.is_running and is_free
	wants_dodge = wants_roll and is_free
