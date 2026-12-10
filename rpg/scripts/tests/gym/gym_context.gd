class_name GymContext
extends RefCounted
## What the Gym hands to each GymMechanic in setup(): the player, the map and the
## player's look. Add fields here when a new mechanic needs something more.

var player: GridCharacter
var map: GymMap
var options: CharacterOptions
## The player's current look. A copy, so mechanics may change it freely.
var appearance: CharacterAppearance
## The starting look. Shared resource: read it, never change it.
var default_appearance: CharacterAppearance


func _init(
		new_player: GridCharacter,
		new_map: GymMap,
		new_options: CharacterOptions,
		new_default_appearance: CharacterAppearance,
) -> void:
	player = new_player
	map = new_map
	options = new_options
	default_appearance = new_default_appearance
	appearance = new_default_appearance.duplicate()


## Rebuilds the player's sprite from appearance, keeping the current animation.
func rebake_player() -> void:
	var sprite := player.sprite
	var animation := sprite.animation
	sprite.sprite_frames = CharacterSpriteBaker.bake_sprite_frames(appearance, options)
	if sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)
	else:
		sprite.play(CharacterSheet.animation_name(CharacterSheet.IDLE, player.facing))
