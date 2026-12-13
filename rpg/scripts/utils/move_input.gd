class_name MoveInput
extends RefCounted
## Static helpers that read movement input for a player-driven GridCharacter:
## the arrows or WASD give 8 directions, the left stick any angle and speed,
## Shift runs, and Space (or the pad's bottom-right face button) dodges.
##
## Input is read directly, so project.godot needs no input actions yet.

## Left-stick values smaller than this are ignored.
const STICK_DEADZONE: float = 0.2


## Returns the move direction: 8 directions from the keyboard, or any angle and
## speed from the left stick. Length 1 at most.
static func read_direction() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		direction.y += 1.0
	if direction != Vector2.ZERO:
		return direction.normalized()
	var stick := Vector2(
			Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(0, JOY_AXIS_LEFT_Y),
	)
	if stick.length() < STICK_DEADZONE:
		return Vector2.ZERO
	return stick.limit_length(1.0)


## Returns true while the run key (Shift) is held.
static func is_run_held() -> bool:
	return Input.is_physical_key_pressed(KEY_SHIFT)


## Returns true while the dodge key (Space, or the pad's B / Circle) is held.
## A roll starts on the press: compare with the last frame.
static func is_dodge_held() -> bool:
	return (
			Input.is_physical_key_pressed(KEY_SPACE)
			or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	)
