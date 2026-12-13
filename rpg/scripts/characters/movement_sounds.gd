class_name MovementSounds
extends CharacterComponent
## Component: the sounds of a GridCharacter moving (owner, 2026-12-13).
##
## - Footsteps on each step of a walk or run (FootfallTracker), from the
##   ground under the feet: grass, dirt, stone (stairs) or wood (floors,
##   bridges). The world says which (surface_at, set by the level like
##   GridCharacter.can_enter). A run's steps are a little louder than a walk's.
## - A dodge roll's whoosh when a roll starts (the gait turns to the roll).
## - Stepping off a ledge: a jump-off whoosh, and a landing thud plus a
##   footstep when the hop touches down (needs elevation_view). A jump action
##   landing thuds too.
##
## Everything it hears comes from the character's state (animation, gait,
## frames), so another player's character sounds the same on every game with
## nothing sent (Documentation/Netcode.md). Sounds: Documentation/Audio.md.

## Ground kinds surface_at can give, each with its footstep sound
## (Sounds id). The world picks one per point.
const GRASS: StringName = &"grass"
const DIRT: StringName = &"dirt"
const STONE: StringName = &"stone"
const WOOD: StringName = &"wood"
const FOOTSTEPS: Dictionary[StringName, StringName] = {
	GRASS: &"sfx_footstep_grass",
	DIRT: &"sfx_footstep_dirt",
	STONE: &"sfx_footstep_stone",
	WOOD: &"sfx_footstep_wood",
}
const ROLL_SOUND: StringName = &"sfx_dodge_roll"
const JUMP_OFF_SOUND: StringName = &"sfx_jump_off"
const LAND_SOUND: StringName = &"sfx_land"

## Optional. Its ledge hops make the jump-off and landing sounds.
@export var elevation_view: ElevationView
## Added to a footstep's volume while walking and while running, in dB.
@export var walk_volume_db: float = -3.0
@export var run_volume_db: float = 0.0
## Added to the footstep played with a landing, in dB.
@export var land_step_volume_db: float = 2.0

## Returns the ground at a point in the character's parent's space, one of
## GRASS, DIRT, STONE or WOOD: func(point: Vector2) -> StringName. Set by
## the level. Defaults to grass everywhere.
var surface_at: Callable = func(_point: Vector2) -> StringName: return GRASS

var _footfalls := FootfallTracker.new()
## Whether the character was rolling last frame, so a roll sounds once.
var _was_rolling: bool = false


func _ready() -> void:
	super()
	if not has_character():
		return
	if elevation_view != null:
		elevation_view.dropped.connect(_on_elevation_view_dropped)
		elevation_view.landed.connect(_on_elevation_view_landed)


func _process(_delta: float) -> void:
	var is_rolling: bool = character.gait == DodgeComponent.ROLL_ANIMATION
	if is_rolling and not _was_rolling:
		_play(ROLL_SOUND)
	_was_rolling = is_rolling
	match _footfalls.check(character, true):
		FootfallTracker.Footfall.STEP:
			var is_running: bool = character.animation == CharacterSheet.RUN
			_play_footstep(run_volume_db if is_running else walk_volume_db)
		FootfallTracker.Footfall.LANDING:
			_play_landing()


## Plays a footstep for the ground under the feet, volume_db louder than its
## own volume.
func _play_footstep(volume_db: float) -> void:
	var surface: StringName = surface_at.call(character.get_feet_position())
	_play(FOOTSTEPS.get(surface, FOOTSTEPS[GRASS]), volume_db)


func _play_landing() -> void:
	_play(LAND_SOUND)
	_play_footstep(land_step_volume_db)


## Plays a sound at the character's feet.
func _play(id: StringName, volume_db: float = 0.0) -> void:
	Sounds.play_at(id, character.get_global_feet_position(), volume_db)


func _on_elevation_view_dropped() -> void:
	_play(JUMP_OFF_SOUND)


func _on_elevation_view_landed() -> void:
	_play_landing()
