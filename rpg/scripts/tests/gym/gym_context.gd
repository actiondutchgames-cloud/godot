class_name GymContext
extends RefCounted
## What the Gym hands to each GymMechanic in setup(): the player, the map, the
## camera, the day/night clock and the weather, the player's interactor, bag, equipment and stats, and the player's
## look. Add fields here when a new mechanic needs something more.

var player: GridCharacter
var map: GymMap
var camera: Camera2D
## The clock of the day and night (time, speed, the sun).
var day_night: DayNightCycle
## The weather (what it is, forcing one).
var weather: WeatherCycle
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
		new_day_night: DayNightCycle,
		new_weather: WeatherCycle,
		new_options: CharacterOptions,
		new_default_appearance: CharacterAppearance,
) -> void:
	player = new_player
	map = new_map
	camera = new_camera
	day_night = new_day_night
	weather = new_weather
	interactor = NodeUtils.find_child_of_type(player, InteractorComponent) as InteractorComponent
	inventory = InventoryComponent.find_on(player)
	equipment = EquipmentComponent.find_on(player)
	stats = NodeUtils.find_child_of_type(player, StatsComponent) as StatsComponent
	options = new_options
	default_appearance = new_default_appearance
	appearance = new_default_appearance.duplicate()


## Rebuilds the player's sprite from appearance, keeping the current animation.
func rebake_player() -> void:
	CharacterSpriteBaker.apply_to(player.sprite, appearance, options, player.facing)
