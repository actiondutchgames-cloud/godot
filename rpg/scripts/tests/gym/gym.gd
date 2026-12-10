extends Node2D
## The Gym: a sandbox room for trying out mechanics one at a time.
##
## The core is always on: the map, the player with free movement, the camera,
## and a status line. Everything else is a GymMechanic under the Mechanics node;
## each one adds its own controls and a line in the help panel. See
## Documentation/Gym.md for how to add a mechanic.
##
## Input is read directly so project.godot needs no input actions yet.

## Left-stick values smaller than this are ignored.
const STICK_DEADZONE: float = 0.2
const CORE_HELP: String = (
		"Arrows / WASD / left stick: move   Shift: run\n"
		+ "Ramps lead up onto walls; walk off a gold-edged ledge to drop down"
)

@export var options: CharacterOptions
@export var default_appearance: CharacterAppearance

@onready var _map: GymMap = %Map
@onready var _player: GridCharacter = %Player
@onready var _player_elevation: ElevationView = %Elevation
@onready var _player_interactor: InteractorComponent = %Interactor
@onready var _player_inventory: InventoryComponent = %Inventory
@onready var _player_equipment: EquipmentComponent = %Equipment
@onready var _player_stats: StatsComponent = %Stats
@onready var _camera: Camera2D = %Camera
@onready var _mechanics: Node = %Mechanics
@onready var _status: Label = %Status
@onready var _help: Label = %Help


func _ready() -> void:
	# The player moves before this node's _process, so the camera follows its
	# new position instead of lagging a frame behind. Input then applies on the
	# next frame, which isn't noticeable.
	_player.process_priority = -1
	_player.tile_size = GymMap.TILE
	_player.feet_offset = GymMap.FEET_OFFSET
	_player.can_enter = _map.can_enter
	_player.elevation_at = _map.elevation_at
	_player.get_solids = _map.get_solids
	_player_elevation.level_height = _map.level_height
	_player.place_at(_map.player_start)
	var context := GymContext.new(
			_player,
			_map,
			_camera,
			_player_interactor,
			_player_inventory,
			_player_equipment,
			_player_stats,
			options,
			default_appearance,
	)
	context.rebake_player()
	var help_lines: Array[String] = [CORE_HELP]
	for child: Node in _mechanics.get_children():
		if not child is GymMechanic:
			push_warning("Gym: %s isn't a GymMechanic, skipping it." % child.name)
			continue
		var mechanic := child as GymMechanic
		# Process Mode = Disabled switches a mechanic off: no setup, no help line.
		if not mechanic.can_process():
			continue
		mechanic.setup(context)
		var help := mechanic.get_help()
		if not help.is_empty():
			help_lines.append(help)
	_help.text = "\n".join(help_lines)
	_camera.position = _player.position


func _process(_delta: float) -> void:
	_player.move_direction = _read_direction()
	_player.is_running = Input.is_physical_key_pressed(KEY_SHIFT)
	_camera.position = _player.position
	_status.text = "FPS %d   position %s   cell %s   level %d (%.2f)   facing %s   %s" % [
		Engine.get_frames_per_second(),
		_player.position.round(),
		_player.cell,
		_player.level,
		_player.elevation,
		_player.facing,
		_player.sprite.animation,
	]


## Returns the move direction: 8 directions from the keyboard, or any angle and
## speed from the left stick.
func _read_direction() -> Vector2:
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
