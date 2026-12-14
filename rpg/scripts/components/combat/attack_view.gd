class_name AttackView
extends CharacterComponent
## Component: shows a character's auto attacks (AutoAttackComponent.attack_shown).
##
## - The swing: CharacterSheet.ATTACK for the main hand, ATTACK_OFF for the off
##   hand when dual wielding. A gesture, so walking goes on.
## - The weapon's swing sound.
## - A melee weapon: a quick slash or stab (ItemData.attack_effect) in front of
##   the character, where the weapon sweeps or thrusts (owner, 2026-12-14).
## - A weapon that shoots or throws (ItemData.projectile): the arrow, dagger or
##   bolt flies from the character to the target, taking
##   AutoAttackComponent.get_travel_time(), so it arrives with the hit, and
##   leaves a small stab where it lands.
##
## Only shows: every game runs it from what it already knows (the host's report
## of an attack), nothing here is sent over the network. Documentation/Combat.md.
##
## Effect and projectile sheets hold their frames in two rows: row 0 points
## east, row 1 south-east. The other six of the 8 directions are those turned
## by quarter turns. They're drawn in the character's parent (the world), from a
## small pool of sprites built as needed and reused.

## Effect id (ItemData.attack_effect) -> its sheet (EFFECT_FRAMES of
## EFFECT_SIZE).
const EFFECTS: Dictionary[StringName, Texture2D] = {
	&"slash": preload("res://assets/sprites/effects/fx_attack_slash.png"),
	&"stab": preload("res://assets/sprites/effects/fx_attack_stab.png"),
}
## Projectile id (ItemData.projectile) -> its sheet (frames of
## PROJECTILE_SIZE).
const PROJECTILES: Dictionary[StringName, Texture2D] = {
	&"arrow": preload("res://assets/sprites/effects/fx_projectile_arrow.png"),
	&"dagger": preload("res://assets/sprites/effects/fx_projectile_dagger.png"),
	&"bolt": preload("res://assets/sprites/effects/fx_projectile_bolt.png"),
}
## Without a weapon: a punch. TODO: placeholder sound and effect (owner to tune).
const UNARMED_SOUND: StringName = &"sfx_weapon_swing"
const UNARMED_EFFECT: StringName = &"stab"
## Where a projectile lands: a small stab.
const IMPACT_EFFECT: StringName = &"stab"
## Must match build_effects.py.
const EFFECT_SIZE: int = 32
const EFFECT_FRAMES: int = 4
const PROJECTILE_SIZE: int = 16
const SHEET_ROWS: int = 2
const FRAMES_PER_SECOND: float = 16.0
## Pixels from the character's middle to a swing effect's middle, toward the
## target: where the weapon sweeps.
const SWING_OFFSET: float = 14.0
## Pixels from the character's middle to where a projectile starts.
const LAUNCH_OFFSET: float = 8.0
## Most sprites on screen at once from one character; the oldest is reused.
const POOL_SIZE: int = 6
## Drawn over characters standing in the same place.
const EFFECT_Z_INDEX: int = 1

## The attacks to show.
@export var auto_attack: AutoAttackComponent

## Sprites, built as needed (up to POOL_SIZE).
var _sprites: Array[Sprite2D] = []
## Sprite -> what it shows while it plays. Only the ones playing.
var _shown: Dictionary[Sprite2D, Shown] = {}


## One effect or projectile playing on a sprite.
class Shown:
	var age: float = 0.0
	## Seconds it plays (a projectile: its flight).
	var duration: float = 0.0
	var frame_count: int = 1
	## A projectile: where it left from and what it flies to (null for an
	## effect, which stays put).
	var start := Vector2.ZERO
	var target: TargetableComponent = null


func _ready() -> void:
	super()
	set_process(false)
	if not has_character():
		return
	if auto_attack == null:
		push_warning("AttackView: no auto_attack set, doing nothing.")
		return
	auto_attack.attack_shown.connect(_on_attack_shown)


func _exit_tree() -> void:
	# The sprites live in the world, not under this node.
	for sprite: Sprite2D in _sprites:
		if is_instance_valid(sprite):
			sprite.queue_free()
	_sprites.clear()
	_shown.clear()


func _process(delta: float) -> void:
	for sprite: Sprite2D in _shown.keys():
		var shown: Shown = _shown[sprite]
		shown.age += delta
		if shown.target != null:
			_fly(sprite, shown)
		if shown.age >= shown.duration:
			_finish(sprite, shown)
			continue
		sprite.frame_coords.x = int(shown.age * FRAMES_PER_SECOND) % shown.frame_count
	set_process(not _shown.is_empty())


## Returns the frame row and quarter turns that point an effect from the
## nearest of the 8 directions to direction: row 0 points east, row 1
## south-east, each turned a quarter clockwise per turn (y grows downward).
static func get_orientation(direction: Vector2) -> Vector2i:
	var octant: int = posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	return Vector2i(octant % 2, octant / 2)


## Returns the unit vector of the nearest of the 8 directions to direction.
static func get_snapped_direction(direction: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(direction.angle(), PI / 4.0))


## Shows a slash or stab in front of the character, toward target.
func _show_swing(effect: StringName, target: TargetableComponent) -> void:
	var toward := _ground_direction(target)
	var point := character.global_position + get_snapped_direction(toward) * SWING_OFFSET
	_start(EFFECTS.get(effect, null), EFFECT_SIZE, point, toward, EFFECT_FRAMES / FRAMES_PER_SECOND)


## Sends a projectile from the character to target, arriving after the
## flight time the hit waits for.
func _launch(weapon: ItemData, target: TargetableComponent, hand: EquipmentComponent.Slot) -> void:
	var toward := _ground_direction(target)
	var start := character.global_position + get_snapped_direction(toward) * LAUNCH_OFFSET
	var shown := _start(PROJECTILES.get(weapon.projectile, null), PROJECTILE_SIZE, start, toward,
			auto_attack.get_travel_time(target, hand))
	if shown != null:
		shown.start = start
		shown.target = target


## Starts a sheet playing at point, pointed along direction, for duration
## seconds. Returns what plays, or null without a sheet or a world to draw in.
func _start(texture: Texture2D, frame_size: int, point: Vector2, direction: Vector2,
		duration: float) -> Shown:
	var parent := character.get_parent() as Node2D
	if texture == null or parent == null:
		return null
	var sprite := _take_sprite(parent)
	var orientation := get_orientation(direction)
	var shown := Shown.new()
	shown.duration = maxf(duration, 0.01)
	shown.frame_count = maxi(texture.get_width() / frame_size, 1)
	sprite.texture = texture
	sprite.hframes = shown.frame_count
	sprite.vframes = SHEET_ROWS
	sprite.frame_coords = Vector2i(0, orientation.x)
	sprite.rotation = orientation.y * PI / 2.0
	sprite.global_position = point
	sprite.visible = true
	_shown[sprite] = shown
	set_process(true)
	return shown


## Moves a projectile along its flight, toward where its target is now.
func _fly(sprite: Sprite2D, shown: Shown) -> void:
	if not is_instance_valid(shown.target) or shown.target.body == null:
		shown.age = shown.duration
		return
	var end := shown.target.get_global_hit_point()
	sprite.global_position = shown.start.lerp(end, minf(shown.age / shown.duration, 1.0))


## Ends what a sprite shows; a projectile that reached its target leaves a
## stab there.
func _finish(sprite: Sprite2D, shown: Shown) -> void:
	sprite.visible = false
	_shown.erase(sprite)
	var target := shown.target
	if target != null and is_instance_valid(target) and target.body != null:
		_start(EFFECTS[IMPACT_EFFECT], EFFECT_SIZE, target.get_global_hit_point(),
				target.get_global_hit_point() - shown.start, EFFECT_FRAMES / FRAMES_PER_SECOND)


## Returns the direction from the character's feet to where target stands:
## the way the character faces it.
func _ground_direction(target: TargetableComponent) -> Vector2:
	return target.get_global_ground_position() - character.get_global_feet_position()


## Returns a sprite to draw on: a hidden one, a new one while the pool isn't
## full, else the one that has played longest.
func _take_sprite(parent: Node2D) -> Sprite2D:
	for sprite: Sprite2D in _sprites:
		if not _shown.has(sprite):
			return sprite
	if _sprites.size() < POOL_SIZE:
		var sprite := Sprite2D.new()
		sprite.name = "AttackEffect"
		sprite.z_index = EFFECT_Z_INDEX
		parent.add_child(sprite)
		_sprites.append(sprite)
		return sprite
	var oldest: Sprite2D = _sprites[0]
	for sprite: Sprite2D in _sprites:
		if _shown[sprite].age > _shown[oldest].age:
			oldest = sprite
	_shown.erase(oldest)
	return oldest


func _on_attack_shown(target: TargetableComponent, hand: EquipmentComponent.Slot) -> void:
	var is_off_hand := hand == EquipmentComponent.Slot.OFF_HAND
	character.play_gesture(CharacterSheet.ATTACK_OFF if is_off_hand else CharacterSheet.ATTACK)
	var weapon := auto_attack.get_weapon(hand)
	var sound: StringName = weapon.swing_sound if weapon != null else UNARMED_SOUND
	if not sound.is_empty():
		Sounds.play_at(sound, character.global_position)
	if not is_instance_valid(target) or target.body == null:
		return
	if weapon != null and not weapon.projectile.is_empty():
		_launch(weapon, target, hand)
	else:
		_show_swing(weapon.attack_effect if weapon != null else UNARMED_EFFECT, target)
