class_name RollbackMovementComponent
extends CharacterComponent
## Component: steps a networked player's character on netfox's ticks, from
## that player's input (PlayerNetInput), instead of every frame
## (GridCharacter.steps_itself is off).
##
## netfox calls _rollback_tick() for each tick it simulates: the newest ticks,
## and past ones again when the host's state for them arrives (the player's
## own game) or a player's late input does (the host). Every tick starts from
## the saved state of the one before, so a step must only depend on that
## state and the input.
##
## Between ticks netfox smooths the position (TickInterpolator), so the cell
## and elevation are worked out again each frame from where it's drawn.
## Made by PlayerReplicator. Documentation/Netcode.md.

## The player's input for the tick being simulated.
var input: PlayerNetInput

## Where the character was drawn when its ground was last worked out, so a
## character standing still doesn't look up its elevation every frame.
var _ground_position: Vector2 = Vector2.INF


func _process(_delta: float) -> void:
	if character.position == _ground_position:
		return
	_ground_position = character.position
	character.refresh_ground()


func _rollback_tick(delta: float, _tick: int, _is_fresh: bool) -> void:
	if input == null:
		return
	# The input came over the network: steering out of range is no steering.
	var direction: Vector2 = input.move_direction
	if not PlayerNetInput.is_valid_direction(direction):
		direction = Vector2.ZERO
	character.step(delta, direction, input.is_running, input.wants_dodge)
