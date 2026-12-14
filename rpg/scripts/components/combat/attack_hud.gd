class_name AttackHud
extends Node2D
## The local player's auto attack at a glance (owner, 2026-12-14):
##
## - A swing timer: a small bar under the character that fills from one
##   attack to the next, and stays full while the next attack is waiting (out
##   of range).
## - The target's attack range: a circle around the locked target as far as
##   the player's attacks reach (TargetableComponent.show_range()), green
##   while the player is within it.
##
## A child of the player's character, so it follows it. Only on the local
## player: it shows this player's own timing. Works the same on a client,
## from the attacks the host reports (AutoAttackComponent.attack_shown) and
## the intervals the client works out itself. Documentation/Combat.md.

## The bar's colours. TODO: placeholder look.
const BACK_COLOR := Color(0.08, 0.06, 0.06, 0.8)
const FILL_COLOR := Color(0.95, 0.8, 0.35)
const READY_COLOR := Color(1.0, 0.98, 0.85)

## The attacks to follow.
@export var auto_attack: AutoAttackComponent
## Where the bar's middle is, from the character's position (under its feet).
@export var bar_offset := Vector2(0.0, 19.0)
## Bar size in pixels.
@export var bar_size := Vector2(16.0, 2.0)

var _target: TargetableComponent = null
## Seconds since the last attack, and the wait it started.
var _elapsed: float = 0.0
var _interval: float = 0.0


func _ready() -> void:
	visible = false
	set_process(false)
	if auto_attack == null:
		push_warning("AttackHud: no auto_attack set, doing nothing.")
		return
	auto_attack.target_changed.connect(_on_auto_attack_target_changed)
	auto_attack.attack_shown.connect(_on_auto_attack_attack_shown)


## Keeps the bar filling and the range circle's colour up to date while
## locked.
func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	if _elapsed < _interval:
		_elapsed += delta
		queue_redraw()
	_target.show_range(auto_attack.get_attack_range(), auto_attack.is_in_range(_target))


func _draw() -> void:
	var box := Rect2(bar_offset - bar_size * 0.5, bar_size)
	draw_rect(box.grow(1.0), BACK_COLOR)
	var fraction := get_fraction()
	draw_rect(Rect2(box.position, Vector2(box.size.x * fraction, box.size.y)),
			READY_COLOR if fraction >= 1.0 else FILL_COLOR)


## Returns how full the swing timer is: 0 just after an attack, 1 when the
## next one can land.
func get_fraction() -> float:
	return clampf(_elapsed / _interval, 0.0, 1.0) if _interval > 0.0 else 1.0


func _on_auto_attack_target_changed(target: TargetableComponent) -> void:
	if is_instance_valid(_target):
		_target.show_range(0.0, false)
	_target = target
	visible = target != null
	set_process(target != null)
	queue_redraw()


func _on_auto_attack_attack_shown(_shown_target: TargetableComponent,
		hand: EquipmentComponent.Slot) -> void:
	_elapsed = 0.0
	_interval = auto_attack.get_attack_interval(hand)
	queue_redraw()
