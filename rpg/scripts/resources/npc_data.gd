class_name NpcData
extends Resource
## Everything about one NPC that isn't nodes: its look, what it says and the
## quest it offers.
##
## Lives in data/npcs/<name>.tres, next to its scene scenes/npcs/<name>.tscn
## (CLAUDE.md → "Core data pattern"). Text is stored as localization keys
## (Documentation/Localization.md), never as the words themselves.

## Stable id, e.g. &"old_man". Same as the file's base name.
@export var id: StringName = &""
## Localization key of the NPC's name, e.g. &"npc.old_man.name". Not shown
## anywhere yet. TODO: show it once there is a dialogue box or name tag.
@export var name_key: StringName = &""
## The NPC's look, built from the same parts and colours as the player's
## (data/characters/character_options.tres).
@export var appearance: CharacterAppearance
## What it says when talked to, one page per entry (localization keys), in
## order. F moves to the next page; F on the last one ends the conversation.
## With a quest, these lines end in its offer (Accept / Deny buttons).
## Lines may use rich text (RichText: [quest], [item], [place] colour tags).
@export var lines: Array[StringName] = []
## The colour of the umbrella it holds in the rain (HeldUmbrella): the id of
## one of the cloth colours (data/characters/character_options.tres), e.g.
## &"red". Empty: a random cloth colour each time the NPC is made.
@export var umbrella_color: StringName = &""
## The pitch of its voice, the babble played as it talks
## (SpeechBubbleComponent.voice_pitch): 1 is normal, lower is deeper.
@export_range(0.5, 2.0, 0.01) var voice_pitch: float = 1.0

@export_group("Quest")
## The quest it offers at the end of lines, or null for none. It's offered
## until the player takes it.
@export var quest: QuestData
## What it says after the player accepts, or denies, the quest. Empty: the
## conversation just ends.
@export var accept_lines: Array[StringName] = []
@export var deny_lines: Array[StringName] = []
## What it says, instead of lines, once the player has taken the quest (and
## doesn't have its item yet).
@export var quest_taken_lines: Array[StringName] = []
## What it says when the player brings the quest's item: the quest is handed
## in as the conversation starts (item taken, reward paid).
@export var turn_in_lines: Array[StringName] = []
## What it says once the quest is completed.
@export var quest_done_lines: Array[StringName] = []
