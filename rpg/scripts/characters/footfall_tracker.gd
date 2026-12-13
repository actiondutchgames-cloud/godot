class_name FootfallTracker
extends RefCounted
## Tells when a GridCharacter's foot comes down: on the walk and run
## animations' step frames (CharacterSheet.STEP_FRAMES), and when a jump
## lands. Call check() every frame; each footfall is reported once. Shared by
## the things that happen on a footfall: dust (DustPuffs) and footstep sounds
## (MovementSounds).

## What check() saw this frame.
enum Footfall {
	NONE,
	STEP,
	LANDING,
}

## The sprite frame seen last time, so a step counts once (-1 when not
## stepping or jumping, so the first frame of a walk counts too).
var _last_frame: int = -1


## Returns whether a foot came down on the character's frame now. With
## counts_walking false only running counts (dust only rises from a run).
func check(character: GridCharacter, counts_walking: bool) -> Footfall:
	var animation: StringName = character.animation
	var is_stepping: bool = (
			(animation == CharacterSheet.RUN
			or (counts_walking and animation == CharacterSheet.WALK))
			and character.is_moving()
	)
	var is_jumping: bool = animation == CharacterSheet.JUMP
	if not (is_stepping or is_jumping) or character.sprite == null:
		_last_frame = -1
		return Footfall.NONE
	var frame: int = character.sprite.frame
	var footfall := Footfall.NONE
	if frame != _last_frame and frame in CharacterSheet.STEP_FRAMES[animation]:
		footfall = Footfall.LANDING if is_jumping else Footfall.STEP
	_last_frame = frame
	return footfall
