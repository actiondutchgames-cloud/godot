class_name Sounds
extends RefCounted
## Plays sound effects: in the world, where they happen (play_at()), and
## in the interface (play_ui()). Static only, like LocalizationDB: call
## Sounds.play_at(&"sfx_door_open", global_position) from anywhere.
##
## A sound's id is its file name without the variant number: the id
## &"sfx_footstep_grass" plays one of assets/audio/sfx/sfx_footstep_grass_01.wav,
## _02.wav... picked at random (the folder comes from the prefix: FOLDERS).
## Adding a variant is adding a file with the next number; replacing a sound
## is saving over its file. Each sound's loudness and how much its pitch
## varies are in SOUNDS. Documentation/Audio.md.
##
## World sounds are heard from the camera (Godot's 2D listener): quieter
## further away and panned left or right. They go to the SFX bus, interface
## sounds to the UI bus, ambience to the Ambience and Outdoors buses
## (default_bus_layout.tres, AmbiencePlayer).
##
## Sounds are only ever played locally (Documentation/Netcode.md: visuals and
## sounds are never sent). Each game plays them from the state or event it
## already has: a door opening, a character's walk animation.
##
## The players are a small pool of nodes made once, under the scene tree's
## root, so they outlive a scene change and keep playing while the game is
## paused (the inventory and pause menu pause it).

## The buses sounds go to (default_bus_layout.tres).
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"
const BUS_AMBIENCE: StringName = &"Ambience"
const BUS_OUTDOORS: StringName = &"Outdoors"
## Where a sound's files are, by the prefix of its id.
const ROOT: String = "res://assets/audio/"
const FOLDERS: Dictionary[String, String] = {
	"sfx_": "sfx/",
	"ui_": "ui/",
	"amb_": "ambience/",
}
## A file is <id>_<NN>.wav, NN from 01 up to this.
const VARIANT_FORMAT: String = "%s%s%s_%02d.wav"
const MAX_VARIANTS: int = 32
## Sound id -> [volume in dB, pitch variation]. Pitch variation 0.08 plays it
## between 92% and 108% of its pitch each time, so repeats don't sound
## copied. Sounds not listed play at 0 dB and their own pitch.
## TODO: placeholder mix, tune by ear (owner).
const SOUNDS: Dictionary[StringName, Array] = {
	&"sfx_footstep_grass": [-14.0, 0.1],
	&"sfx_footstep_dirt": [-14.0, 0.1],
	&"sfx_footstep_stone": [-16.0, 0.08],
	&"sfx_footstep_wood": [-13.0, 0.08],
	&"sfx_land": [-8.0, 0.08],
	&"sfx_jump_off": [-10.0, 0.08],
	&"sfx_dodge_roll": [-7.0, 0.08],
	&"sfx_item_pickup": [-6.0, 0.03],
	&"sfx_item_bag_full": [-6.0, 0.0],
	&"sfx_weapon_draw_sword": [-6.0, 0.05],
	&"sfx_weapon_sheathe_sword": [-8.0, 0.05],
	&"sfx_weapon_draw_dagger": [-7.0, 0.05],
	&"sfx_weapon_draw_bow": [-6.0, 0.04],
	&"sfx_weapon_draw_blunt": [-7.0, 0.06],
	&"sfx_weapon_draw_spear": [-6.0, 0.06],
	&"sfx_weapon_draw_magic": [-9.0, 0.02],
	&"sfx_weapon_draw_shield": [-7.0, 0.06],
	&"sfx_weapon_stow": [-10.0, 0.08],
	&"sfx_weapon_swing": [-9.0, 0.1],
	&"sfx_hit_straw": [-6.0, 0.1],
	&"sfx_skill_kick": [-7.0, 0.08],
	&"sfx_door_open": [-6.0, 0.06],
	&"sfx_door_close": [-6.0, 0.06],
	&"sfx_gate_open": [-7.0, 0.06],
	&"sfx_gate_close": [-7.0, 0.06],
	&"sfx_umbrella_open": [-9.0, 0.08],
	&"sfx_umbrella_close": [-10.0, 0.08],
	&"sfx_npc_voice": [-12.0, 0.04],
	&"sfx_quest_item_shimmer_loop": [-14.0, 0.0],
	&"ui_click": [-12.0, 0.05],
	&"ui_menu_open": [-12.0, 0.0],
	&"ui_menu_close": [-12.0, 0.0],
	&"ui_inventory_open": [-8.0, 0.04],
	&"ui_inventory_close": [-8.0, 0.04],
	&"ui_character_open": [-8.0, 0.04],
	&"ui_character_close": [-8.0, 0.04],
	&"ui_skillbook_open": [-8.0, 0.03],
	&"ui_skillbook_close": [-8.0, 0.03],
	&"ui_page_turn": [-11.0, 0.08],
	&"ui_skill_place": [-10.0, 0.04],
	&"ui_cheat_open": [-12.0, 0.0],
	&"ui_cheat_close": [-12.0, 0.0],
	&"ui_item_lift": [-14.0, 0.05],
	&"ui_item_place": [-10.0, 0.05],
	&"ui_equip": [-7.0, 0.06],
	&"ui_unequip": [-8.0, 0.06],
	&"ui_quest_accept": [-8.0, 0.0],
	&"ui_quest_complete": [-6.0, 0.0],
	&"amb_rain_loop": [-6.0, 0.0],
	&"amb_rain_muffled_loop": [-4.0, 0.0],
	&"amb_beach_loop": [-12.0, 0.0],
	&"amb_breeze": [-14.0, 0.1],
	&"amb_wind_gust": [-10.0, 0.1],
	&"amb_birds": [-16.0, 0.08],
	&"amb_crickets": [-18.0, 0.06],
}
## Players in the pool: world sounds at once, and interface sounds at once.
## When all are busy the one that started longest ago is cut off.
const WORLD_PLAYERS: int = 24
const UI_PLAYERS: int = 6
## Pixels from the camera at which a world sound can no longer be heard, and
## how steeply it fades on the way (1 is even, higher fades faster near the
## camera). The Gym's view is about 384 px across.
const MAX_DISTANCE: float = 420.0
const ATTENUATION: float = 1.5
## The lowest pitch a sound plays at, however it's varied (0 would stall it).
const MIN_PITCH: float = 0.01

## Sound id -> its loaded variants (Array[AudioStream]), loaded the first
## time the sound plays.
static var _streams: Dictionary[StringName, Array] = {}
## Ids already warned about, so a missing sound warns once.
static var _missing: Dictionary[StringName, bool] = {}
static var _pool: Node = null
## Sounds asked for before the pool joined the tree, played once it has.
static var _waiting: Array[Callable] = []
static var _world_players: Array[AudioStreamPlayer2D] = []
static var _ui_players: Array[AudioStreamPlayer] = []
static var _next_world: int = 0
static var _next_ui: int = 0


## Plays a sound in the world at a point (global coordinates), heard from
## the camera. volume_db is added to the sound's own volume; pitch
## multiplies its pitch (a character's voice). Does nothing if the sound has
## no files.
static func play_at(
		id: StringName,
		global_position: Vector2,
		volume_db: float = 0.0,
		pitch: float = 1.0,
) -> void:
	var stream := get_stream(id)
	if stream == null:
		return
	if not _is_pool_ready():
		_waiting.append(play_at.bind(id, global_position, volume_db, pitch))
		return
	var player: AudioStreamPlayer2D = _world_players[_next_world]
	_next_world = _pick_next(_world_players, _next_world)
	player.global_position = global_position
	player.stream = stream
	player.volume_db = _get_play_volume(id, volume_db)
	player.pitch_scale = get_play_pitch(id, pitch)
	player.play()


## Plays an interface sound (not placed in the world). Does nothing if the
## sound has no files.
static func play_ui(id: StringName, volume_db: float = 0.0) -> void:
	var stream := get_stream(id)
	if stream == null:
		return
	if not _is_pool_ready():
		_waiting.append(play_ui.bind(id, volume_db))
		return
	var player: AudioStreamPlayer = _ui_players[_next_ui]
	_next_ui = _pick_next(_ui_players, _next_ui)
	player.stream = stream
	player.volume_db = _get_play_volume(id, volume_db)
	player.pitch_scale = get_play_pitch(id)
	player.play()


## Returns one of a sound's variants, picked at random, or null if it has no
## files (a warning says so once).
static func get_stream(id: StringName) -> AudioStream:
	var variants: Array = _get_variants(id)
	if variants.is_empty():
		return null
	var stream: AudioStream = variants.pick_random()
	return stream


## Returns a sound's own volume, in dB (SOUNDS).
static func get_volume_db(id: StringName) -> float:
	var settings: Array = SOUNDS.get(id, [])
	return settings[0] if not settings.is_empty() else 0.0


## Returns the pitch to play a sound at this time: pitch, varied at random
## by the sound's pitch variation (SOUNDS). For players made elsewhere
## (AmbiencePlayer's occasional sounds).
static func get_play_pitch(id: StringName, pitch: float = 1.0) -> float:
	var settings: Array = SOUNDS.get(id, [0.0, 0.0])
	var variation: float = settings[1]
	return maxf(MIN_PITCH, pitch * randf_range(1.0 - variation, 1.0 + variation))


## Returns a new 2D player set up for a looping sound placed in the world
## (a quest item's shimmer), for the caller to add as a child and start.
## Its stream is null if the sound has no files.
static func make_world_player(id: StringName) -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	_set_up_world_player(player)
	player.stream = get_stream(id)
	player.volume_db = get_volume_db(id)
	return player


## Returns a new player set up for a sound that isn't placed in the world
## (an ambience loop), on a bus, for the caller to add as a child and start.
## Its stream is null if the sound has no files.
static func make_player(id: StringName, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	player.stream = get_stream(id)
	player.volume_db = get_volume_db(id)
	return player


static func _get_variants(id: StringName) -> Array:
	if _streams.has(id):
		return _streams[id]
	var variants: Array[AudioStream] = []
	var folder: String = _get_folder(id)
	for number: int in range(1, MAX_VARIANTS + 1):
		var path: String = VARIANT_FORMAT % [ROOT, folder, id, number]
		if not ResourceLoader.exists(path):
			break
		var stream := load(path) as AudioStream
		if stream != null:
			variants.append(stream)
	if variants.is_empty() and not _missing.has(id):
		_missing[id] = true
		push_warning("Sounds: no files for %s (looked for %s)."
				% [id, VARIANT_FORMAT % [ROOT, folder, id, 1]])
	_streams[id] = variants
	return variants


static func _get_folder(id: StringName) -> String:
	for prefix: String in FOLDERS:
		if id.begins_with(prefix):
			return FOLDERS[prefix]
	return ""


## Returns the volume to play a sound at: its own plus volume_db.
static func _get_play_volume(id: StringName, volume_db: float) -> float:
	return get_volume_db(id) + volume_db


## Returns the pool index to use after index: the next idle player, or the
## one after index (the oldest) if every player is busy. Never index itself:
## its player is about to start a sound, so it's the newest, not free.
static func _pick_next(players: Array, index: int) -> int:
	for step: int in range(1, players.size()):
		var candidate: int = (index + step) % players.size()
		if not players[candidate].playing:
			return candidate
	return (index + 1) % players.size()


## Makes the pool the first time a sound plays. It joins the tree at the end
## of the frame (the root may be busy adding a scene); sounds asked for
## before then wait for it (_waiting). Returns true once the pool can play.
static func _is_pool_ready() -> bool:
	if _pool == null:
		_build_pool()
	return _pool.is_inside_tree()


static func _build_pool() -> void:
	_pool = Node.new()
	_pool.name = "Sounds"
	_pool.process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in WORLD_PLAYERS:
		var player := AudioStreamPlayer2D.new()
		_set_up_world_player(player)
		_pool.add_child(player)
		_world_players.append(player)
	for i: int in UI_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_UI
		_pool.add_child(player)
		_ui_players.append(player)
	_pool.ready.connect(_play_waiting, CONNECT_ONE_SHOT)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child.call_deferred(_pool)


static func _play_waiting() -> void:
	var waiting := _waiting.duplicate()
	_waiting.clear()
	for play: Callable in waiting:
		play.call()


static func _set_up_world_player(player: AudioStreamPlayer2D) -> void:
	player.bus = BUS_SFX
	player.max_distance = MAX_DISTANCE
	player.attenuation = ATTENUATION
