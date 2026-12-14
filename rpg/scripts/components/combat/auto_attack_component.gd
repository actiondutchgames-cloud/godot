class_name AutoAttackComponent
extends CharacterComponent
## Component: locks the character onto a target and attacks it again and
## again with its main-hand weapon (owner, 2026-12-13, after World of
## Warcraft): right-click something to lock on and start, right-click off it
## to stop.
##
## - While locked, the character faces the target whichever way it moves
##   (GridCharacter.facing_target) and can keep moving: an attack lands whenever
##   the swing timer is ready and the target is within the weapon's range. Out
##   of range the timer waits, full, and the next attack lands as soon as the
##   target is back in range.
## - The time between attacks is the weapon's attack_speed divided by the
##   Dexterity multiplier (StatsComponent.get_attack_speed_multiplier()). The
##   range and damage are the weapon's (ItemData.attack_range, damage);
##   without a weapon that attacks the character fights unarmed (UNARMED_*).
## - No attacks while rolling (DodgeComponent). The lock is dropped when the
##   target goes, runs out of health or is more than lock_distance away.
## - Changing or dropping the target doesn't restart the timer, so switching
##   can't attack faster.
## - Dual wielding (owner, 2026-12-14): with a weapon that attacks in each hand
##   (an off-hand dagger or wand), the hands take turns, main hand first. After
##   each attack the wait is that hand's weapon speed times DUAL_WIELD_SPEED,
##   so each weapon keeps its own pace and attacks come twice as often. The
##   reach is the shorter weapon's, so both always land.
## - Weapons that shoot or throw (ItemData.projectile: the bow, throwing
##   daggers, wands) land their hit when the projectile arrives: after
##   get_travel_time(), if the target is still there. The swing and the shot
##   show at once (attack_shown); attacked comes with the hit.
##
## Only the game that decides runs it (offline, or the host for every
## player). In a client's game is_remote is set: asking for a target only
## emits target_requested for CombatReplicator to ask the host, and the
## target and attacks are shown as the host reports them (set_target(),
## play_attack()). How an attack looks and sounds is AttackView's, from
## attack_shown. Documentation/Combat.md, Netcode.md.

## Emitted when the locked target changes (null: none).
signal target_changed(target: TargetableComponent)
## Emitted on a client (is_remote) when the player asks to lock onto a target
## (null: to unlock). The host decides.
signal target_requested(target: TargetableComponent)
## Emitted when an attack's hit lands, in the game that decides: target took
## damage (its health is already lower). At once for a melee weapon, when the
## projectile arrives for one that shoots.
signal attacked(target: TargetableComponent, damage: int, hand: EquipmentComponent.Slot)
## Emitted in every game when the character attacks target with a hand
## (EquipmentComponent.Slot MAIN_HAND or OFF_HAND), to show it (the swing, its
## sound and effect: AttackView; the swing timer: SwingTimerBar). Never
## decides anything.
signal attack_shown(target: TargetableComponent, hand: EquipmentComponent.Slot)

## Attacking with no weapon: reach in pixels, seconds between attacks and
## damage. TODO: placeholders (owner to tune).
const UNARMED_RANGE: float = 36.0
const UNARMED_SPEED: float = 2.0
const UNARMED_DAMAGE: int = 1
## Dual wielding: each hand's wait after its attack, as a share of its weapon's
## attack_speed. 0.5: the hands alternate evenly. TODO: placeholder (owner to
## tune).
const DUAL_WIELD_SPEED: float = 0.5
## The hands that attack.
const MAIN_HAND := EquipmentComponent.Slot.MAIN_HAND
const OFF_HAND := EquipmentComponent.Slot.OFF_HAND

## What the character holds (main hand). Optional: without it, unarmed.
@export var equipment: EquipmentComponent
## Its stats, for Dexterity. Optional: without it, no speed-up.
@export var stats: StatsComponent
## Pixels from the target beyond which the lock can't be made, and is
## dropped. TODO: placeholder (owner to tune).
@export var lock_distance: float = 320.0

## True in a client's game: the host decides targets and attacks.
var is_remote: bool = false:
	set(value):
		is_remote = value
		_update_processing()

var _target: TargetableComponent = null
## Seconds until the next attack may land (0: ready).
var _swing_left: float = 0.0
## The hand that attacks next when dual wielding.
var _next_hand: EquipmentComponent.Slot = MAIN_HAND


func _ready() -> void:
	super()
	_update_processing()


func _process(delta: float) -> void:
	_swing_left = maxf(_swing_left - delta, 0.0)
	if _target == null:
		# Only counting down the last attack's timer.
		_update_processing()
		return
	if not _is_lock_kept(_target):
		set_target(null)
		return
	if _swing_left > 0.0 or not is_in_range(_target) or _is_rolling():
		return
	_attack()


## Returns the locked target, or null.
func get_target() -> TargetableComponent:
	return _target


## The player asks to lock onto target, or to unlock (null). Locks at once
## if this game decides and the target can be locked; on a client, asks the
## host (target_requested).
func request_target(target: TargetableComponent) -> void:
	if target == _target:
		return
	if is_remote:
		target_requested.emit(target)
	elif target == null or can_target(target):
		set_target(target)


## Returns true if the character may lock onto target: it can be targeted,
## isn't the character itself, and is within lock_distance.
func can_target(target: TargetableComponent) -> bool:
	return (
			has_character() and target != null and target.body != character
			and _is_lock_kept(target)
	)


## Locks onto target (null: unlocks) without checking it: for the game that
## decides once it has, and for showing the host's choice on a client.
func set_target(target: TargetableComponent) -> void:
	if target == _target:
		return
	_target = target
	if has_character():
		character.facing_target = target.body if target != null else null
	_update_processing()
	target_changed.emit(target)


## Returns true if target is within the weapon's reach of the character's
## feet.
func is_in_range(target: TargetableComponent) -> bool:
	return target.distance_from(character.get_global_feet_position()) <= get_attack_range()


## Returns the weapon a hand attacks with, or null: unarmed in the main hand,
## no attack from the off hand.
func get_weapon(hand: EquipmentComponent.Slot = MAIN_HAND) -> ItemData:
	if equipment == null:
		return null
	var weapon := equipment.get_item(hand)
	return weapon if weapon != null and weapon.can_attack() else null


## Returns true if both hands hold a weapon that attacks.
func is_dual_wielding() -> bool:
	return get_weapon(MAIN_HAND) != null and get_weapon(OFF_HAND) != null


## Returns the reach of an attack, in pixels: the main hand's, or the
## shorter weapon's when dual wielding.
func get_attack_range() -> float:
	var weapon := get_weapon()
	var reach: float = weapon.attack_range if weapon != null else UNARMED_RANGE
	if is_dual_wielding():
		reach = minf(reach, get_weapon(OFF_HAND).attack_range)
	return reach


## Returns the seconds to wait after an attack with a hand: its weapon's
## attack speed (DUAL_WIELD_SPEED of it when dual wielding), sped up by
## Dexterity.
func get_attack_interval(hand: EquipmentComponent.Slot = MAIN_HAND) -> float:
	var weapon := get_weapon(hand)
	var seconds: float = weapon.attack_speed if weapon != null else UNARMED_SPEED
	if is_dual_wielding():
		seconds *= DUAL_WIELD_SPEED
	return seconds / stats.get_attack_speed_multiplier() if stats != null else seconds


## Returns the seconds a hand's projectile takes to reach target (0 for a
## melee weapon): from the character to where the target is hit. Every game
## works it out the same way, so the projectile it shows arrives with the hit.
func get_travel_time(target: TargetableComponent,
		hand: EquipmentComponent.Slot = MAIN_HAND) -> float:
	var weapon := get_weapon(hand)
	if weapon == null or weapon.projectile.is_empty() or weapon.projectile_speed <= 0.0:
		return 0.0
	var distance := character.global_position.distance_to(target.get_global_hit_point())
	return distance / weapon.projectile_speed


## Returns the damage of one attack with a hand.
func get_damage(hand: EquipmentComponent.Slot = MAIN_HAND) -> int:
	var weapon := get_weapon(hand)
	return weapon.damage if weapon != null else UNARMED_DAMAGE


## Shows an attack on target with a hand (attack_shown). Every game shows
## it: the one that decides from _attack(), the others when the host reports
## the attack.
func play_attack(target: TargetableComponent, hand: EquipmentComponent.Slot = MAIN_HAND) -> void:
	attack_shown.emit(target, hand)


func _attack() -> void:
	var is_dual := is_dual_wielding()
	var hand: EquipmentComponent.Slot = _next_hand if is_dual else MAIN_HAND
	_next_hand = OFF_HAND if is_dual and hand == MAIN_HAND else MAIN_HAND
	_swing_left = get_attack_interval(hand)
	play_attack(_target, hand)
	var damage := get_damage(hand)
	var travel := get_travel_time(_target, hand)
	if travel <= 0.0:
		_land_hit(_target, damage, hand)
	else:
		get_tree().create_timer(travel, false).timeout.connect(
				_land_hit.bind(_target, damage, hand))


## A hit lands on target (it may have gone or emptied while a projectile flew).
func _land_hit(target: TargetableComponent, damage: int, hand: EquipmentComponent.Slot) -> void:
	if not is_instance_valid(target) or not target.can_be_targeted():
		return
	attacked.emit(target, target.take_hit(damage), hand)


## Returns true if a lock on target can be made or kept: it's still there
## with health, and within lock_distance.
func _is_lock_kept(target: TargetableComponent) -> bool:
	return (
			is_instance_valid(target) and target.can_be_targeted()
			and target.distance_from(character.get_global_feet_position()) <= lock_distance
	)


func _is_rolling() -> bool:
	return character.dodge != null and character.dodge.is_rolling()


## Runs only while this game decides and there's a target, or the last
## attack's timer is still counting down (so unlocking doesn't pause it).
func _update_processing() -> void:
	set_process(
			has_character() and not is_remote and (_target != null or _swing_left > 0.0))
