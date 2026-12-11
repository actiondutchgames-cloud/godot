extends GymMechanic
## Debug: stands in for levelling up, so the substat unlock at
## Stats.UNLOCK_THRESHOLD (100) can be tried. Works while the character
## screen is open, so the reveal can be watched.
##
## P / M: level up once, putting the level's points (Stats.points_for_level())
## into Physical / Mental, split evenly across its substats (Shift: ten levels
## at once). 1–6: level up once, putting the points straight into Strength,
## Constitution, Dexterity, Intelligence, Will or Faith, which only works once
## that attribute is unlocked (no level is used up otherwise). The level is
## the Gym's own count, starting at 1 and stopping at Stats.LEVEL_CAP; there's
## no XP yet. No class bonuses.
## Documentation/Stats.md.

## Which key puts points into which attribute.
const ATTRIBUTE_KEYS: Dictionary[Key, Stats.Stat] = {
	KEY_P: Stats.Stat.PHYSICAL,
	KEY_M: Stats.Stat.MENTAL,
}
## Which key puts points into which substat.
const SUBSTAT_KEYS: Dictionary[Key, Stats.Substat] = {
	KEY_1: Stats.Substat.STRENGTH,
	KEY_2: Stats.Substat.CONSTITUTION,
	KEY_3: Stats.Substat.DEXTERITY,
	KEY_4: Stats.Substat.INTELLIGENCE,
	KEY_5: Stats.Substat.WILL,
	KEY_6: Stats.Substat.FAITH,
}
## Levels one Shift+P / Shift+M press gives.
const SHIFT_LEVELS: int = 10
## Help line ({levels}, {threshold}), a localization key.
const HELP_KEY: StringName = &"gym.help.stat_training"

## The debug level, raised by each press.
var _level: int = 1


func _unhandled_input(event: InputEvent) -> void:
	var key := _get_pressed_key(event)
	if ATTRIBUTE_KEYS.has(key):
		var levels := SHIFT_LEVELS if Input.is_key_pressed(KEY_SHIFT) else 1
		for _index: int in mini(levels, Stats.LEVEL_CAP - _level):
			context.stats.add_attribute_points(ATTRIBUTE_KEYS[key], _level_up())
	elif SUBSTAT_KEYS.has(key):
		var substat: Stats.Substat = SUBSTAT_KEYS[key]
		if context.stats.can_assign_substat(substat) and _level < Stats.LEVEL_CAP:
			context.stats.add_substat_points(substat, _level_up())
	else:
		return
	get_viewport().set_input_as_handled()


func setup(new_context: GymContext) -> void:
	super(new_context)
	# Keeps reading keys while an open screen pauses the Gym.
	process_mode = Node.PROCESS_MODE_ALWAYS


func get_help() -> String:
	return LocalizationDB.localize_format(HELP_KEY, {
		"levels": SHIFT_LEVELS,
		"threshold": Stats.UNLOCK_THRESHOLD,
	})


## Raises the debug level by one and returns the points that level gives.
func _level_up() -> int:
	_level += 1
	return Stats.points_for_level(_level)
