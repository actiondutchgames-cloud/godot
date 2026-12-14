class_name GymContext
extends RefCounted
## What the Gym hands to each GymMechanic in setup(): the player, the map, the
## camera, the day/night clock and the weather (and the sky replicator that
## changes them), the player's interactor, bag, equipment, stats, combat
## state, target lock, learned skills and hotbar, the component that draws
## their gear, the player's look and their placeholder name. Add fields here
## when a new mechanic needs something more.

var player: GridCharacter
var map: GymMap
var camera: Camera2D
## The clock of the day and night (time, speed, the sun).
var day_night: DayNightCycle
## The weather (what it is, forcing one).
var weather: WeatherCycle
## Changes the time and the weather: at once, and in multiplayer through the
## host (SkyReplicator). Mechanics change the sky through this, not directly.
var sky: SkyReplicator
## The player's Interactor component: what the player can use with F.
var interactor: InteractorComponent
## The player's bag and what they're wearing.
var inventory: InventoryComponent
var equipment: EquipmentComponent
## The player's stats (base plus equipment).
var stats: StatsComponent
## Whether the player is engaged in combat.
var combat: CombatComponent
## The player's target lock and auto attacks.
var auto_attack: AutoAttackComponent
## The player's learned skills (the skill book) and their hotbar.
var skills: SkillsComponent
var hotbar: HotbarComponent
## Draws the player's look with their gear, and their weapons in combat.
var equipment_look: EquipmentLook
var options: CharacterOptions
## The player's current look. A copy, so mechanics may change it freely.
var appearance: CharacterAppearance
## The starting look. Shared resource: read it, never change it.
var default_appearance: CharacterAppearance
## The player's name (a localization key), shown on the character screen and
## the player frame. TODO: placeholder until naming exists.
var character_name_key: StringName = &"gym.character_name"


func _init(
		new_player: GridCharacter,
		new_map: GymMap,
		new_camera: Camera2D,
		new_day_night: DayNightCycle,
		new_weather: WeatherCycle,
		new_sky: SkyReplicator,
		new_options: CharacterOptions,
		new_default_appearance: CharacterAppearance,
) -> void:
	player = new_player
	map = new_map
	camera = new_camera
	day_night = new_day_night
	weather = new_weather
	sky = new_sky
	interactor = NodeUtils.find_child_of_type(player, InteractorComponent) as InteractorComponent
	inventory = InventoryComponent.find_on(player)
	equipment = EquipmentComponent.find_on(player)
	stats = NodeUtils.find_child_of_type(player, StatsComponent) as StatsComponent
	combat = NodeUtils.find_child_of_type(player, CombatComponent) as CombatComponent
	auto_attack = NodeUtils.find_child_of_type(player, AutoAttackComponent) as AutoAttackComponent
	skills = SkillsComponent.find_on(player)
	hotbar = HotbarComponent.find_on(player)
	equipment_look = NodeUtils.find_child_of_type(player, EquipmentLook) as EquipmentLook
	options = new_options
	default_appearance = new_default_appearance
	appearance = new_default_appearance.duplicate()


## Rebuilds the player's sprite from appearance, with what they wear, keeping
## the current animation.
func rebake_player() -> void:
	if equipment_look != null:
		equipment_look.set_look(appearance, options)
	else:
		CharacterSpriteBaker.apply_to(player.sprite, appearance, options, player.facing)
