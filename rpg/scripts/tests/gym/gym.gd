extends Node2D
## The Gym: a sandbox room for trying out mechanics one at a time.
##
## The core is always on: the map, the player with free movement, the camera,
## and a status line. Everything else is a GymMechanic under the Mechanics node;
## each one adds its own controls and a line in the help panel. See
## Documentation/Gym.md for how to add a mechanic.
##
## NPCs (Npc scenes placed under the Map) are hooked up to the map like the
## player and stand where they're placed, solid. Training dummies placed under
## the Map are snapped to their cell, made solid and cast a shadow; the Combat
## mechanic makes them the player's combat targets.
##
## Multiplayer: the Network node (NetworkSession) hosts and joins games from
## the pause menu's Multiplayer box; its Replicator puts other players'
## characters under the Map, which the Gym hooks up like the player. The host
## runs the world: Sky (SkyReplicator) shares its time and weather, World
## (WorldReplicator) its doors, items on the ground and NPCs
## (Documentation/Multiplayer.md).
##
## The day/night cycle (DayNight) and its weather grade the screen by
## themselves; the Gym passes their light on to the map's shadows. Ambience
## (AmbiencePlayer) plays the weather and the time of day; the Gym tells it
## when the player is inside a building. Characters' footsteps
## (MovementSounds) ask the map what the ground is made of.
##
## Movement is read directly (MoveInput), with Space for a dodge roll (the
## player's DodgeComponent). The help panel is a HelpLabel.
##
## Cheat menu (owner, 2026-12-14): in the editor and debug builds the ` key
## (toggle_cheat_menu) slides out the CheatMenu, with each mechanic's debug
## actions as buttons (GymMechanic.add_cheats()) and a Help panel toggle;
## the Gym has no debug keys. In a release build there is no cheat menu and
## ` hides or shows the help panel as before.
##
## All text comes from LocalizationDB. The help panel and status line are
## rebuilt when the language changes (the pause menu's settings).

## The core controls' help lines (localization keys), above the mechanics'.
const CORE_HELP: Array[StringName] = [
	&"gym.help.move",
	&"gym.help.dodge",
	&"gym.help.ramps",
	&"gym.help.pause",
]
## The last core help line: the cheat menu where it exists, else the help
## toggle (localization keys).
const CHEATS_HELP_KEY: StringName = &"gym.help.cheats"
const TOGGLE_HELP_KEY: StringName = &"gym.help.toggle_help"
## The cheat menu's scene, made only where cheats are allowed (CheatMenu).
const CHEAT_MENU_PATH: String = "res://scenes/ui/cheat_menu.tscn"
## Above the windows and their dim (layer 10), so it works with them open.
const CHEAT_LAYER: int = 20
## The cheat menu section of the Gym's own cheats (localization key).
const GYM_CHEATS_KEY: StringName = &"gym.cheat.section.gym"
const HELP_CHEAT_KEY: StringName = &"gym.cheat.help_panel"
## The status line with {fps}, {position}, {cell}, {level}, {elevation},
## {facing} and {animation} (localization key).
const STATUS_KEY: StringName = &"gym.status"

@export var options: CharacterOptions
@export var default_appearance: CharacterAppearance

## The mechanics that were set up, for their help lines.
var _active_mechanics: Array[GymMechanic] = []
## The status line's text in the player's language, looked up when the
## language changes rather than every frame.
var _status_format: String = ""
## Whether the dodge key was down last frame (a roll starts on the press).
var _was_dodge_held: bool = false
## Null in a release build.
var _cheat_menu: CheatMenu = null

@onready var _map: GymMap = %Map
@onready var _player: GridCharacter = %Player
@onready var _camera: Camera2D = %Camera
@onready var _day_night: DayNightCycle = %DayNight
@onready var _weather: WeatherCycle = $DayNight/Weather
@onready var _mechanics: Node = %Mechanics
@onready var _status: Label = %Status
@onready var _help: HelpLabel = %Help
@onready var _replicator: PlayerReplicator = %Replicator
@onready var _sky: SkyReplicator = %Sky
@onready var _ambience: AmbiencePlayer = %Ambience


func _ready() -> void:
	# The player moves before this node's _process, so the camera follows its
	# new position instead of lagging a frame behind. Input then applies on the
	# next frame, which isn't noticeable.
	_player.process_priority = -1
	_set_up_character(_player)
	_player.place_at(_map.player_start)
	_set_up_npcs()
	_set_up_props()
	_replicator.puppet_added.connect(_set_up_character)
	_player.cell_changed.connect(_on_player_cell_changed)
	_update_indoors(_player.cell)
	_replicator.spawn_cell = _map.player_start
	_day_night.changed.connect(_update_light)
	_weather.changed.connect(_update_light)
	_update_light()
	var context := GymContext.new(
			_player, _map, _camera, _day_night, _weather, _sky, options, default_appearance)
	context.rebake_player()
	_set_up_mechanics(context)
	_set_up_cheat_menu()
	_update_text()
	_camera.position = _player.position


func _process(_delta: float) -> void:
	_player.move_direction = MoveInput.read_direction()
	_player.is_running = MoveInput.is_run_held()
	var is_dodge_held := MoveInput.is_dodge_held()
	if is_dodge_held and not _was_dodge_held and _player.dodge != null:
		_player.dodge.request()
	_was_dodge_held = is_dodge_held
	_camera.position = _player.position
	_status.text = _status_format.format({
		"fps": Engine.get_frames_per_second(),
		"position": _player.position.round(),
		"cell": _player.cell,
		"level": _player.level,
		"elevation": "%.2f" % _player.elevation,
		"facing": _player.facing,
		"animation": _player.sprite.animation,
	})


func _notification(what: int) -> void:
	# Also sent when entering the tree, before the nodes below are ready.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_text()


## Hooks a character up to the map: grid size, feet, where it may walk, the
## ground's height and solids, the height its ElevationView draws, and the
## ground its MovementSounds step on.
func _set_up_character(character: GridCharacter) -> void:
	character.tile_size = GymMap.TILE
	character.feet_offset = GymMap.FEET_OFFSET
	character.can_enter = _map.can_enter
	character.elevation_at = _map.elevation_at
	character.get_solids = _map.get_solids
	var elevation := NodeUtils.find_child_of_type(character, ElevationView) as ElevationView
	if elevation != null:
		elevation.level_height = _map.level_height
	var sounds := NodeUtils.find_child_of_type(character, MovementSounds) as MovementSounds
	if sounds != null:
		sounds.surface_at = _map.surface_at


## Hooks up every NPC placed under the map, snaps it to the middle of the cell
## it was placed in, makes it solid, and lets it follow the weather (its
## umbrella comes out in the rain).
func _set_up_npcs() -> void:
	for child: Node in _map.get_children():
		var npc := child as Npc
		# An NPC with missing data removes itself in its _ready().
		if npc == null or npc.is_queued_for_deletion():
			continue
		_set_up_character(npc)
		npc.set_weather(_weather)
		npc.place_at(npc.cell)
		_map.add_standing_character(npc)


## Snaps every training dummy placed under the map to the middle of the cell
## it was placed in (by its base), makes its foot solid and adds its shadow.
func _set_up_props() -> void:
	for child: Node in _map.get_children():
		var dummy := child as TrainingDummy
		if dummy == null:
			continue
		var cell := Vector2i((dummy.get_base() / GymMap.TILE).floor())
		dummy.position = Vector2(
				cell.x * GymMap.TILE + GymMap.TILE * 0.5,
				GymMap.get_middle_sort_y(cell) - GymMap.FEET_OFFSET,
		)
		_map.add_solids(cell, dummy.get_solids())
		_map.add_shadow_caster(dummy.get_shadow_caster())


## Moves the map's shadows with the sun (or moon) and fades them by the time
## of day and the weather (clouds soften them).
func _update_light() -> void:
	if _day_night.settings == null:
		return
	var strength: float = _day_night.get_grade().shadow_strength * _weather.get_state().shadow_scale
	_map.set_light(
			_day_night.get_shadow_offset(),
			_day_night.get_shadow_across(),
			strength,
			_day_night.settings.shadow_color,
	)


## Muffles the ambience while the player is inside a building.
func _update_indoors(cell: Vector2i) -> void:
	_ambience.set_indoors(_map.building_at(cell) >= 0)


func _on_player_cell_changed(_old_cell: Vector2i, new_cell: Vector2i) -> void:
	_update_indoors(new_cell)


## Sets up every mechanic that's switched on.
func _set_up_mechanics(context: GymContext) -> void:
	for child: Node in _mechanics.get_children():
		if not child is GymMechanic:
			push_warning("Gym: %s isn't a GymMechanic, skipping it." % child.name)
			continue
		var mechanic := child as GymMechanic
		# Process Mode = Disabled switches a mechanic off: no setup, no help line.
		if not mechanic.can_process():
			continue
		mechanic.setup(context)
		_active_mechanics.append(mechanic)


## In the editor and debug builds: makes the cheat menu, on its own layer,
## and lets each mechanic add its cheats. The menu takes the ` key from the
## help panel, which gets a toggle in the menu instead.
func _set_up_cheat_menu() -> void:
	if not CheatMenu.is_allowed():
		return
	var layer := CanvasLayer.new()
	layer.name = "CheatLayer"
	layer.layer = CHEAT_LAYER
	add_child(layer)
	var area := SafeArea.new()
	area.name = "SafeArea"
	layer.add_child(area)
	_cheat_menu = (load(CHEAT_MENU_PATH) as PackedScene).instantiate() as CheatMenu
	area.add_child(_cheat_menu)
	_help.reads_toggle_key = false
	_cheat_menu.add_toggle(GYM_CHEATS_KEY, HELP_CHEAT_KEY, _help.visible, _on_help_toggled)
	for mechanic: GymMechanic in _active_mechanics:
		mechanic.add_cheats(_cheat_menu)


func _on_help_toggled(is_on: bool) -> void:
	_help.visible = is_on


## Shows the help panel (the core controls, then one line per mechanic) and
## looks up the status line, in the player's language.
func _update_text() -> void:
	_status_format = LocalizationDB.localize(STATUS_KEY)
	var help_lines: Array[String] = []
	for key: StringName in CORE_HELP:
		help_lines.append(LocalizationDB.localize(key))
	help_lines.append(LocalizationDB.localize(
			CHEATS_HELP_KEY if _cheat_menu != null else TOGGLE_HELP_KEY))
	for mechanic: GymMechanic in _active_mechanics:
		var help := mechanic.get_help()
		if not help.is_empty():
			help_lines.append(help)
	_help.text = "\n".join(help_lines)
