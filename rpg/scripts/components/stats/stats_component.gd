class_name StatsComponent
extends Node
## Component: a character's stats. Base substats plus what their worn
## equipment adds (ItemData.substat_bonuses); Physical and Mental are the sums
## of their substats.
##
## An attribute's substats are hidden until its base value (gear doesn't
## count) reaches Stats.UNLOCK_THRESHOLD. The unlock is per attribute and
## permanent. Level-up points go into an attribute, split evenly across its
## substats (add_attribute_points()); once it's unlocked they can go into one
## substat (add_substat_points()). Documentation/Stats.md.
##
## TODO: the base values are placeholders, and the stats don't do anything yet.

## Emitted when any value may have changed (base changed, or equipment).
signal changed
## Emitted once when an attribute's substats become visible.
signal unlocked(stat: Stats.Stat)

## Base value of each substat, before equipment. A level 1 character starts
## with 1 in each: Physical 3, Mental 3 (owner, 2026-12-10).
@export var base: Dictionary[Stats.Substat, int] = {
	Stats.Substat.STRENGTH: 1,
	Stats.Substat.CONSTITUTION: 1,
	Stats.Substat.DEXTERITY: 1,
	Stats.Substat.INTELLIGENCE: 1,
	Stats.Substat.WILL: 1,
	Stats.Substat.FAITH: 1,
}
## TODO: placeholders, shown on the character screen. How health, mana and
## movement speed follow from substats, level and gear is still open
## (Documentation/Stats.md).
@export var max_health: int = 100
@export var max_mana: int = 100
## Movement speed as a percent of normal walking speed.
@export var movement_speed: int = 100
## Attributes whose substats the character can see. Saved with the character;
## filled in by itself as base values reach the threshold.
@export var unlocked_attributes: Dictionary[Stats.Stat, bool] = {}
## The equipment whose bonuses count. Optional.
@export var equipment: EquipmentComponent


func _ready() -> void:
	for stat: Stats.Stat in Stats.NAMES:
		_check_unlock(stat)
	if equipment != null:
		equipment.changed.connect(_on_equipment_changed)


## Returns an attribute's base value (the sum of its base substats).
func get_base(stat: Stats.Stat) -> int:
	return Stats.sum_attribute(base, stat)


## Returns a substat's base value, before equipment.
func get_base_substat(substat: Stats.Substat) -> int:
	var value: int = base.get(substat, 0)
	return value


## Returns an attribute with equipment bonuses included.
func get_total(stat: Stats.Stat) -> int:
	var total := get_base(stat)
	if equipment != null:
		total += equipment.get_bonus(stat)
	return total


## Returns a substat with equipment bonuses included.
func get_total_substat(substat: Stats.Substat) -> int:
	var total := get_base_substat(substat)
	if equipment != null:
		total += equipment.get_substat_bonus(substat)
	return total


## Returns the armor rating of what's worn.
func get_armor() -> int:
	return equipment.get_armor() if equipment != null else 0


## Returns the damage of the weapon in the main hand.
func get_damage() -> int:
	return equipment.get_damage() if equipment != null else 0


## Returns how many times faster than its weapon the character auto attacks,
## from its Dexterity with equipment (Stats.get_attack_speed_multiplier()).
func get_attack_speed_multiplier() -> float:
	return Stats.get_attack_speed_multiplier(get_total_substat(Stats.Substat.DEXTERITY))


## Returns true if the character can see an attribute's substats.
func is_unlocked(stat: Stats.Stat) -> bool:
	return unlocked_attributes.get(stat, false)


## Adds level-up points to an attribute, split evenly across its substats
## (3 Physical: +1 Strength, +1 Constitution, +1 Dexterity). Points that don't
## split evenly go to the first substats in order. TODO: confirm the
## remainder rule (only matters if a level ever gives a non-multiple of 3).
func add_attribute_points(stat: Stats.Stat, points: int) -> void:
	var substats: Array = Stats.SUBSTATS[stat]
	@warning_ignore("integer_division")
	var share := points / substats.size()
	var remainder := points % substats.size()
	for index: int in substats.size():
		var substat: Stats.Substat = substats[index]
		var amount := share + (1 if index < remainder else 0)
		base[substat] = get_base_substat(substat) + amount
	_check_unlock(stat)
	changed.emit()


## Returns true if points can go straight into a substat: its attribute is
## unlocked.
func can_assign_substat(substat: Stats.Substat) -> bool:
	return is_unlocked(Stats.ATTRIBUTE_OF[substat])


## Adds level-up points to one substat, which only works once its attribute is
## unlocked. Returns false (and adds nothing) while it's still hidden.
func add_substat_points(substat: Stats.Substat, points: int) -> bool:
	if not can_assign_substat(substat):
		return false
	set_base_substat(substat, get_base_substat(substat) + points)
	return true


## Sets a substat's base value, and unlocks its attribute if that brings it
## to the threshold.
func set_base_substat(substat: Stats.Substat, value: int) -> void:
	base[substat] = value
	_check_unlock(Stats.ATTRIBUTE_OF[substat])
	changed.emit()


## Unlocks an attribute's substats if its base value has reached the
## threshold. Never locks them again.
func _check_unlock(stat: Stats.Stat) -> void:
	if is_unlocked(stat) or get_base(stat) < Stats.UNLOCK_THRESHOLD:
		return
	unlocked_attributes[stat] = true
	unlocked.emit(stat)


func _on_equipment_changed(_slot: EquipmentComponent.Slot) -> void:
	changed.emit()
