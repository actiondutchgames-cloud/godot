class_name Stats
extends RefCounted
## The character stats, their names and how a bonus is written.
##
## TODO: placeholder stats (Physical, Mental). What they do is still open.

enum Stat {
	PHYSICAL,
	MENTAL,
}

const NAMES: Dictionary[Stat, String] = {
	Stat.PHYSICAL: "Physical",
	Stat.MENTAL: "Mental",
}


## Returns a bonus as text, e.g. "+1 Physical" or "-2 Mental".
static func format_bonus(stat: Stat, amount: int) -> String:
	return "%s%d %s" % ["-" if amount < 0 else "+", absi(amount), NAMES[stat]]
