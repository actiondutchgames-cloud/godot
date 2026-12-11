class_name Stats
extends RefCounted
## The character stats, their names and how a bonus is written.
##
## Two attributes, Physical and Mental, each made of three hidden substats.
## Substats are what items and characters really have; an attribute is just
## the sum of its substats. A character only sees an attribute's substats once
## that attribute is unlocked (StatsComponent, Documentation/Stats.md).
##
## TODO: what the stats do in play is still open.

## The attributes everyone sees from the start.
enum Stat {
	PHYSICAL,
	MENTAL,
}

## The hidden substats. Each belongs to one attribute (ATTRIBUTE_OF).
enum Substat {
	STRENGTH,
	CONSTITUTION,
	DEXTERITY,
	INTELLIGENCE,
	WILL,
	FAITH,
}

## Base value an attribute must reach to unlock its substats (base stats
## only, gear doesn't count). Documentation/Stats.md → "Unlocking".
const UNLOCK_THRESHOLD: int = 100
## The highest level a character can reach (owner, 2026-12-10), where SS grade
## starts. Documentation/Classes.md.
const LEVEL_CAP: int = 150

## Level-up points before class bonuses: levelling up to a level at or above a
## key gives its value, until the next key. Levels 2–10: 3; 11–30 (after the
## first class, chosen at 10): 6; 31 and up (after the second, at 30): 9.
## Owner, 2026-12-10. Keys ascending. Documentation/Stats.md.
const LEVEL_POINTS: Dictionary[int, int] = {
	2: 3,
	11: 6,
	31: 9,
}

const NAMES: Dictionary[Stat, String] = {
	Stat.PHYSICAL: "Physical",
	Stat.MENTAL: "Mental",
}
const SUBSTAT_NAMES: Dictionary[Substat, String] = {
	Substat.STRENGTH: "Strength",
	Substat.CONSTITUTION: "Constitution",
	Substat.DEXTERITY: "Dexterity",
	Substat.INTELLIGENCE: "Intelligence",
	Substat.WILL: "Will",
	Substat.FAITH: "Faith",
}
## Each attribute's substats, in the order they're listed on screen.
const SUBSTATS: Dictionary[Stat, Array] = {
	Stat.PHYSICAL: [Substat.STRENGTH, Substat.CONSTITUTION, Substat.DEXTERITY],
	Stat.MENTAL: [Substat.INTELLIGENCE, Substat.WILL, Substat.FAITH],
}
## The attribute each substat belongs to.
const ATTRIBUTE_OF: Dictionary[Substat, Stat] = {
	Substat.STRENGTH: Stat.PHYSICAL,
	Substat.CONSTITUTION: Stat.PHYSICAL,
	Substat.DEXTERITY: Stat.PHYSICAL,
	Substat.INTELLIGENCE: Stat.MENTAL,
	Substat.WILL: Stat.MENTAL,
	Substat.FAITH: Stat.MENTAL,
}


## Returns the sum of an attribute's substats in values (substat -> amount;
## missing substats count as 0).
static func sum_attribute(values: Dictionary[Substat, int], stat: Stat) -> int:
	var total: int = 0
	for substat: Substat in SUBSTATS[stat]:
		total += values.get(substat, 0)
	return total


## Returns true if values lists any of an attribute's substats (even at 0).
static func lists_attribute(values: Dictionary[Substat, int], stat: Stat) -> bool:
	for substat: Substat in SUBSTATS[stat]:
		if values.has(substat):
			return true
	return false


## Returns the points levelling up to level gives, before class bonuses
## (0 for level 1, which isn't a level-up).
static func points_for_level(level: int) -> int:
	var points: int = 0
	for from_level: int in LEVEL_POINTS:
		if level < from_level:
			break
		points = LEVEL_POINTS[from_level]
	return points


## Returns a bonus as text, e.g. "+1 Physical", "-2 Mental" or "+1 Dexterity".
## stat_name is a name from NAMES or SUBSTAT_NAMES.
static func format_bonus(stat_name: String, amount: int) -> String:
	return "%s%d %s" % ["-" if amount < 0 else "+", absi(amount), stat_name]
