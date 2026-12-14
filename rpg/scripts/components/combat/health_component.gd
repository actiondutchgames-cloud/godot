class_name HealthComponent
extends Node
## Component: how much health something has, and taking damage.
##
## Only the game that decides (offline, or the host) calls take_damage(); the
## other games show the host's result with show_hit() (CombatReplicator,
## Documentation/Netcode.md). Both emit the same signals, so whatever reacts to
## a hit (a flash, a sound, a health bar) works the same in every game.
##
## What happens when health runs out is the entity's choice (depleted): a
## training dummy fills up again; later, enemies die. Documentation/Combat.md.

## Emitted whenever health changes.
signal changed(health: int, max_health: int)
## Emitted when a hit lands, after health has dropped by amount.
signal damaged(amount: int)
## Emitted once when take_damage() brings health to 0. Only in the game that
## decides.
signal depleted

## Health when full. TODO: placeholder (owner to tune per entity).
@export var max_health: int = 100

var health: int = 0


func _ready() -> void:
	health = max_health


## Returns true while health is above 0.
func is_alive() -> bool:
	return health > 0


## Returns how full health is, from 0 to 1.
func get_fraction() -> float:
	return float(health) / max_health if max_health > 0 else 0.0


## Takes amount of health away (never below 0) and returns how much was
## taken. Only for the game that decides; see show_hit() for the others.
func take_damage(amount: int) -> int:
	var taken := clampi(amount, 0, health)
	if taken == 0:
		return 0
	health -= taken
	changed.emit(health, max_health)
	damaged.emit(taken)
	if health == 0:
		depleted.emit()
	return taken


## Shows a hit the host decided: health is now new_health (from the host,
## so checked here) after a hit of amount.
func show_hit(amount: int, new_health: int) -> void:
	set_health(new_health)
	if amount > 0:
		damaged.emit(amount)


## Sets health (kept between 0 and max_health), without a hit.
func set_health(value: int) -> void:
	var new_health := clampi(value, 0, max_health)
	if new_health == health:
		return
	health = new_health
	changed.emit(health, max_health)


## Fills health up again.
func refill() -> void:
	set_health(max_health)
