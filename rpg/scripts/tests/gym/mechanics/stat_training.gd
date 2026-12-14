extends GymMechanic
## Debug: stands in for levelling up, so the substat unlock at
## Stats.UNLOCK_THRESHOLD (100) can be tried. Cheat menu buttons (owner,
## 2026-12-14: no debug keys), which work with the character screen open, so
## the reveal can be watched:
##
## - Physical / Mental: level up once, putting the level's points
##   (Stats.points_for_level()) into that attribute, split evenly across its
##   substats; the "x10" buttons level up ten times at once.
## - One button per substat (Strength … Faith): level up once, putting the
##   points straight into it, which only works once its attribute is
##   unlocked (no level is used up otherwise).
##
## The level is the Gym's own count, starting at 1 and stopping at
## Stats.LEVEL_CAP; there's no XP yet. No class bonuses.
## Documentation/Stats.md.

const SECTION_KEY: StringName = &"gym.cheat.section.stats"
## Button text key ({levels}) -> the attribute its points go into.
const ATTRIBUTE_CHEATS: Dictionary[StringName, Stats.Stat] = {
	&"gym.cheat.level_physical": Stats.Stat.PHYSICAL,
	&"gym.cheat.level_mental": Stats.Stat.MENTAL,
}
## Button text key -> the substat its points go into.
const SUBSTAT_CHEATS: Dictionary[StringName, Stats.Substat] = {
	&"gym.cheat.level_strength": Stats.Substat.STRENGTH,
	&"gym.cheat.level_constitution": Stats.Substat.CONSTITUTION,
	&"gym.cheat.level_dexterity": Stats.Substat.DEXTERITY,
	&"gym.cheat.level_intelligence": Stats.Substat.INTELLIGENCE,
	&"gym.cheat.level_will": Stats.Substat.WILL,
	&"gym.cheat.level_faith": Stats.Substat.FAITH,
}
## Same as ATTRIBUTE_CHEATS, ten levels a click.
const ATTRIBUTE_TEN_CHEATS: Dictionary[StringName, Stats.Stat] = {
	&"gym.cheat.level_physical_ten": Stats.Stat.PHYSICAL,
	&"gym.cheat.level_mental_ten": Stats.Stat.MENTAL,
}
## Levels one "x10" click gives.
const TEN_LEVELS: int = 10

## The debug level, raised by each click.
var _level: int = 1


func add_cheats(menu: CheatMenu) -> void:
	for key: StringName in ATTRIBUTE_CHEATS:
		menu.add_button(SECTION_KEY, key, _level_attribute.bind(ATTRIBUTE_CHEATS[key], 1))
	for key: StringName in ATTRIBUTE_TEN_CHEATS:
		menu.add_button(
				SECTION_KEY, key, _level_attribute.bind(ATTRIBUTE_TEN_CHEATS[key], TEN_LEVELS))
	for key: StringName in SUBSTAT_CHEATS:
		menu.add_button(SECTION_KEY, key, _level_substat.bind(SUBSTAT_CHEATS[key]))


## Levels up levels times (up to the cap), each level's points into stat.
func _level_attribute(stat: Stats.Stat, levels: int) -> void:
	for _index: int in mini(levels, Stats.LEVEL_CAP - _level):
		context.stats.add_attribute_points(stat, _level_up())


## Levels up once into substat, if its attribute is unlocked.
func _level_substat(substat: Stats.Substat) -> void:
	if context.stats.can_assign_substat(substat) and _level < Stats.LEVEL_CAP:
		context.stats.add_substat_points(substat, _level_up())


## Raises the debug level by one and returns the points that level gives.
func _level_up() -> int:
	_level += 1
	return Stats.points_for_level(_level)
