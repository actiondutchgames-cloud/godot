class_name StatsComponent
extends Node
## Component: a character's stats, their base values plus what their worn
## equipment adds (ItemData.stat_bonuses).
##
## TODO: the base values are placeholders, and the stats don't do anything yet.

## Emitted when any total may have changed (base changed, or equipment).
signal changed

## Base value of each stat, before equipment.
@export var base: Dictionary[Stats.Stat, int] = {
	Stats.Stat.PHYSICAL: 10,
	Stats.Stat.MENTAL: 10,
}
## The equipment whose bonuses count. Optional.
@export var equipment: EquipmentComponent


func _ready() -> void:
	if equipment != null:
		equipment.changed.connect(_on_equipment_changed)


## Returns a stat's base value, before equipment.
func get_base(stat: Stats.Stat) -> int:
	var value: int = base.get(stat, 0)
	return value


## Returns a stat with equipment bonuses included.
func get_total(stat: Stats.Stat) -> int:
	var total: int = base.get(stat, 0)
	if equipment == null:
		return total
	for slot: EquipmentComponent.Slot in EquipmentComponent.SLOT_TYPES:
		var item := equipment.get_item(slot)
		if item != null:
			total += item.get_bonus(stat)
	return total


## Sets a stat's base value.
func set_base(stat: Stats.Stat, value: int) -> void:
	base[stat] = value
	changed.emit()


func _on_equipment_changed(_slot: EquipmentComponent.Slot) -> void:
	changed.emit()
