class_name DodgeComponent
extends CharacterComponent
## Component: a dodge roll. Asked for (request()), the character rolls a
## fixed distance in the direction it's steered (or the way it faces when
## standing still), and nothing can hit it for the first part of the roll
## (is_invulnerable()). Then it has to wait out a cooldown before the next.
##
## The character runs the roll from its own step() (GridCharacter.dodge), so
## it works the same whether the character steps itself every frame or
## netfox steps it on fixed ticks. Everything the roll needs to carry on from
## one step to the next is in the three state variables below, which netfox
## saves and restores when it replays past ticks (Documentation/Netcode.md).
##
## Hits must ask is_invulnerable() while netfox is replaying the tick they
## land on (in a _rollback_tick()), so a roll the host learns of late still
## counts: the generous dodge rule.
##
## The roll plays CharacterSheet.ROLL, sped up or slowed to fit duration.

## The animation of the roll.
const ROLL_ANIMATION: StringName = CharacterSheet.ROLL
## Flickers per second while invulnerable, and the sprite's opacity on the
## off beat.
const FLICKER_RATE: float = 20.0
const FLICKER_ALPHA: float = 0.4

## Pixels the roll covers (two and a half tiles).
@export var distance: float = 80.0
## Seconds the roll takes.
@export var duration: float = 0.3
## Seconds from the roll's start during which hits miss.
@export var invulnerable_time: float = 0.2
## Seconds after a roll ends before the next can start.
@export var cooldown: float = 0.4

## State, saved and restored by netfox: seconds of roll left (0 when not
## rolling), seconds until another roll may start, and the roll's direction
## (length 1).
var time_left: float = 0.0
var cooldown_left: float = 0.0
var direction: Vector2 = Vector2.ZERO

## A roll was asked for and not yet taken (take_request()).
var _is_requested: bool = false
## Seconds the sprite has flickered, for the flicker's beat.
var _flicker_time: float = 0.0


## Returns the character's DodgeComponent (GridCharacter.dodge), or null.
static func find_on(entity: Node) -> DodgeComponent:
	var character := entity as GridCharacter
	return character.dodge if character != null else null


## Flickers the sprite while hits miss. Touches the sprite only while it
## flickers and once when it stops, not every frame.
func _process(delta: float) -> void:
	if character.sprite == null:
		return
	if not is_invulnerable():
		if _flicker_time > 0.0:
			_flicker_time = 0.0
			character.sprite.self_modulate.a = 1.0
		return
	_flicker_time += delta
	var is_off_beat: bool = int(_flicker_time * FLICKER_RATE) % 2 == 1
	character.sprite.self_modulate.a = FLICKER_ALPHA if is_off_beat else 1.0


## Asks for a roll. The next step takes it if the character can roll then.
func request() -> void:
	_is_requested = true


## Returns whether a roll was asked for since the last call, and forgets it.
func take_request() -> bool:
	var was_requested: bool = _is_requested
	_is_requested = false
	return was_requested


## Returns true while the character is rolling.
func is_rolling() -> bool:
	return time_left > 0.0


## Returns true while hits should miss the character: the start of a roll.
## Never outside a roll, even if invulnerable_time is set longer than duration.
func is_invulnerable() -> bool:
	return is_rolling() and time_left > duration - invulnerable_time


## One step of delta seconds, from GridCharacter.step(): starts a roll if
## wants_roll and the cooldown is over, steered by steering (or the facing).
## Returns true if a roll moved the character this step (walking is skipped
## then), false if there is none.
func step(delta: float, steering: Vector2, wants_roll: bool) -> bool:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	if wants_roll and not is_rolling() and cooldown_left <= 0.0 and duration > 0.0:
		direction = _roll_direction(steering)
		time_left = duration
		cooldown_left = duration + cooldown
	if not is_rolling():
		return false
	var rolled: float = minf(delta, time_left)
	time_left -= rolled
	character.facing = CharacterSheet.nearest_direction(direction)
	character.step_by(direction * distance * rolled / duration, delta)
	character.gait = ROLL_ANIMATION
	character.gait_scale = _get_roll_speed_scale()
	return true



## The way a roll goes: where the character is steered, or where it faces.
func _roll_direction(steering: Vector2) -> Vector2:
	if not steering.is_zero_approx():
		return steering.normalized()
	var facing_step: Vector2i = CharacterSheet.DIRECTION_VECTORS.get(
			character.facing, Vector2i.DOWN)
	return Vector2(facing_step).normalized()


## The sprite speed that fits the roll animation into the roll.
func _get_roll_speed_scale() -> float:
	var timing: Array = CharacterSheet.ANIMATIONS.get(ROLL_ANIMATION, [])
	if timing.size() < 3 or timing[2] <= 0.0:
		return 1.0
	var seconds: float = float(timing[1]) / timing[2]
	return seconds / duration
