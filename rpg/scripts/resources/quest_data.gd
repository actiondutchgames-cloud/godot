class_name QuestData
extends Resource
## One quest: what it's called and what it asks. Data only, no scene
## (CLAUDE.md → "Core data pattern"); lives in data/quests/<id>.tres.
##
## First version, made for the Gym's quest offer (2026-12-12): one item to
## bring back, paid in currency. Other objectives, rewards and progress are TBD (Architecture.md → "Data pattern"); which
## quests a character has taken is kept by its QuestLogComponent.

## Stable id, e.g. &"lost_book". Same as the file's base name.
@export var id: StringName = &""
## Localization key of the quest's name. Not shown yet (no quest screen).
@export var title_key: StringName = &""
## Localization key of what the quest asks. Not shown yet.
@export var description_key: StringName = &""
## The item to bring back. Having it in the bag (or a container's slots) when
## talking to the quest giver hands the quest in: the item is taken. Null: the
## quest can't be handed in yet (other objectives are TBD).
@export var required_item: ItemData
## Currency paid when it's handed in. TODO: placeholder (1 gold); other
## rewards (items, experience) are TBD.
@export var reward_currency: int = 0
