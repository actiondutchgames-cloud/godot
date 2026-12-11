class_name Rarity
extends RefCounted
## The rarity scale shared by items and classes, its names and colours.
## Owner, 2026-12-10: Common, Uncommon, Rare, Epic, Legendary, Mythic, coloured
## white, green, blue, purple, gold, red. Documentation/Items.md → "Rarity".
##
## Rarity is separate from a character's Grade: an F grade character can have
## a Rare class.

## Lowest to highest. Saved as numbers in .tres files: add new tiers at the
## end only.
enum Tier {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY,
	MYTHIC,
}

## Localization keys of the tiers' names.
const NAMES: Dictionary[Tier, StringName] = {
	Tier.COMMON: &"rarity.common",
	Tier.UNCOMMON: &"rarity.uncommon",
	Tier.RARE: &"rarity.rare",
	Tier.EPIC: &"rarity.epic",
	Tier.LEGENDARY: &"rarity.legendary",
	Tier.MYTHIC: &"rarity.mythic",
}
## Text colour for each tier (item names, class names). The hues are the
## owner's; the exact values are placeholders tuned to read on the navy UI.
## TODO: confirm with the UI art (ArtStyle.md).
const COLORS: Dictionary[Tier, Color] = {
	Tier.COMMON: Color("#f4f1ea"),
	Tier.UNCOMMON: Color("#6fd16f"),
	Tier.RARE: Color("#5b9cf0"),
	Tier.EPIC: Color("#b67be8"),
	Tier.LEGENDARY: Color("#eac45c"),
	Tier.MYTHIC: Color("#e8504a"),
}
