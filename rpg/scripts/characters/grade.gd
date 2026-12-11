class_name Grade
extends RefCounted
## A character's grade: how far along they are, from F to SSS. Grades follow
## level, and their thresholds are the levels where classes unlock. Separate
## from class rarity (an F grade character can have a Rare class).
## Owner, 2026-12-10. Documentation/Stats.md → "Grades".

## Lowest to highest. Saved as numbers: add new grades at the end only.
enum Tier {
	F,
	D,
	C,
	B,
	A,
	S,
	SS,
	SSS,
}

## The grades' letters. The same in every language, so not localized.
const NAMES: Dictionary[Tier, String] = {
	Tier.F: "F",
	Tier.D: "D",
	Tier.C: "C",
	Tier.B: "B",
	Tier.A: "A",
	Tier.S: "S",
	Tier.SS: "SS",
	Tier.SSS: "SSS",
}
## How a grade is written, e.g. "F grade" (localization key).
const FORMAT_KEY: StringName = &"grade.format"
## The level a grade starts at, lowest first. SSS isn't reached by level: only
## by massive quest lines and world-level feats (not built yet).
const MIN_LEVEL: Dictionary[Tier, int] = {
	Tier.F: 1,
	Tier.D: 10,
	Tier.C: 30,
	Tier.B: 60,
	Tier.A: 90,
	Tier.S: 120,
	Tier.SS: 150,
}


## Returns the grade a level gives (never SSS).
static func for_level(level: int) -> Tier:
	var grade := Tier.F
	for tier: Tier in MIN_LEVEL:
		if level < MIN_LEVEL[tier]:
			break
		grade = tier
	return grade


## Returns a grade as text in the player's language, e.g. "F grade".
static func format(tier: Tier) -> String:
	return LocalizationDB.localize_format(FORMAT_KEY, {"grade": NAMES[tier]})
