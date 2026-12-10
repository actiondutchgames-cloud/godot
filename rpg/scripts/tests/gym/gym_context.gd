class_name GymContext
extends RefCounted
## What the Gym hands to each GymMechanic in setup(): the player, the map, the
## camera, the player's interactor, bag, equipment and stats, and the player's look. Add fields here when
## a new mechanic needs something more.

var player: GridCharacter
var map: GymMap
var camera: Camera2D
## The player's Interactor component: what the player can use with F.
var interactor: InteractorComponent
## The player's bag and what they're wearing.
var inventory: InventoryComponent
var equipment: EquipmentComponent
## The player's stats (base plus equipment).
var stats: StatsComponent
var options: CharacterOptions
## The player's current look. A copy, so mechanics may change it freely.
var appearance: CharacterAppearance
## The starting look. Shared resource: read it, never change it.
var default_appearance: CharacterAppearance


func _init(
		new_player: GridCharacter,
		new_map: GymMap,
		new_camera: Camera2D,
		new_interactor: InteractorComponent,
		new_inventory: InventoryComponent,
		new_equipment: EquipmentComponent,
		new_stats: StatsComponent,
		new_options: CharacterOptions,
		new_default_appearance: CharacterAppearance,
) -> void:
	player = new_player
	map = new_map
	camera = new_camera
	interactor = new_interactor
	inventory = new_inventory
	equipment = new_equipment
	stats = new_stats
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
