class_name DustPuffs
extends CharacterComponent
## Component: little puffs of dust kicked up behind a running GridCharacter.
##
## A puff starts where a running foot lands (CharacterSheet.STEP_FRAMES), and
## two at once when a jump lands or the character lands a hop down a ledge (the
## hop needs elevation_view). Puffs are a small pool of Sprite2Ds built once and added
## next to the character, so they stay where they were kicked up and y-sort
## like anything else on the map.
## Art: assets/sprites/effects/fx_dust_puff.png (Documentation/CharacterArt.md
## → "Ground shadow and dust").

const TEXTURE: Texture2D = preload("res://assets/sprites/effects/fx_dust_puff.png")
## Frames side by side in TEXTURE.
const FRAMES: int = 4
## Puffs sort this many pixels behind the feet, so a character standing in its
## own dust is drawn over it.
const SORT_BEHIND: float = 1.0

## Optional. Draws the character at its height: puffs start on the ground it
## draws, and landing a hop kicks up dust. Set in the scene, like character.
@export var elevation_view: ElevationView
## Seconds each frame of a puff shows.
@export var frame_time: float = 0.07
## How fast a puff drifts back from the way the character runs, in px/s.
@export var drift_speed: float = 14.0
## How far behind (x) and beside (y) the feet a puff starts, in pixels.
@export var spawn_offset: Vector2 = Vector2(4.0, 3.0)
## Puffs that can show at once. The oldest is reused when all are busy.
@export_range(1, 16) var pool_size: int = 6

var _puffs: Array[_Puff] = []
var _next_puff: int = 0
## Puffs still playing, so frames without dust don't walk the pool.
var _active_count: int = 0
## The frame seen last time, so a step only puffs once (-1 when not running or
## jumping, so the first frame of a run puffs too).
var _last_frame: int = -1
## Alternates puffs between the left and right foot.
var _foot_side: float = 1.0


func _ready() -> void:
	super()
	if not has_character():
		return
	# Deferred: the character's parent may still be setting up its children.
	_build.call_deferred()
	if elevation_view != null:
		elevation_view.landed.connect(_on_elevation_view_landed)


func _exit_tree() -> void:
	for puff: _Puff in _puffs:
		if is_instance_valid(puff.sprite):
			puff.sprite.queue_free()
	_puffs.clear()
	_active_count = 0


func _process(delta: float) -> void:
	_check_steps()
	if _active_count > 0:
		_update_puffs(delta)


## Starts a puff on the frame a running foot lands, and two when a jump lands.
func _check_steps() -> void:
	var animation: StringName = character.animation
	var is_running: bool = animation == CharacterSheet.RUN and character.is_moving()
	var is_jumping: bool = animation == CharacterSheet.JUMP
	if not (is_running or is_jumping) or character.sprite == null:
		_last_frame = -1
		return
	var frame: int = character.sprite.frame
	if frame != _last_frame and frame in CharacterSheet.STEP_FRAMES[animation]:
		_spawn()
		if is_jumping:
			_spawn()
	_last_frame = frame


## Starts a puff behind the feet, beside whichever foot is next. Standing still
## (landing a hop), puffs go out to the sides instead.
func _spawn() -> void:
	if _puffs.is_empty():
		return
	var puff: _Puff = _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	if not puff.sprite.visible:
		_active_count += 1
	var back: Vector2 = -character.velocity.normalized()
	var across: Vector2 = Vector2(-back.y, back.x) if back != Vector2.ZERO else Vector2.RIGHT
	across *= _foot_side
	_foot_side = -_foot_side
	puff.sprite.position = (character.get_feet_position() + back * spawn_offset.x
			+ across * spawn_offset.y - Vector2(0.0, SORT_BEHIND))
	var ground: float = elevation_view.get_ground_offset() if elevation_view != null else 0.0
	puff.sprite.offset = Vector2(0.0, ground - TEXTURE.get_height() * 0.5)
	puff.sprite.frame = 0
	puff.sprite.visible = true
	puff.age = 0.0
	puff.drift = (back if back != Vector2.ZERO else across) * drift_speed


## Plays the puffs that are showing, hiding each once its last frame is done.
func _update_puffs(delta: float) -> void:
	for puff: _Puff in _puffs:
		if not puff.sprite.visible:
			continue
		puff.age += delta
		var frame: int = int(puff.age / frame_time)
		if frame >= FRAMES:
			puff.sprite.visible = false
			_active_count -= 1
			continue
		puff.sprite.frame = frame
		puff.sprite.position += puff.drift * delta


## Builds the pool next to the character, so puffs stay where they start.
func _build() -> void:
	var parent: Node = character.get_parent()
	if parent == null:
		return
	for i: int in pool_size:
		var sprite := Sprite2D.new()
		sprite.name = "DustPuff%d" % i
		sprite.texture = TEXTURE
		sprite.hframes = FRAMES
		sprite.visible = false
		parent.add_child(sprite)
		_puffs.append(_Puff.new(sprite))


func _on_elevation_view_landed() -> void:
	_spawn()
	_spawn()


class _Puff:
	var sprite: Sprite2D
	var age: float = 0.0
	var drift: Vector2 = Vector2.ZERO

	func _init(puff_sprite: Sprite2D) -> void:
		sprite = puff_sprite
