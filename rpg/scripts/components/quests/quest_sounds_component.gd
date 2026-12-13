class_name QuestSoundsComponent
extends Node
## Component: plays a short phrase when the player takes a quest and a jingle
## when they hand one in (owner, 2026-12-13: a special jingle for completing a
## quest). Goes on the player's own character only: these are interface
## sounds, heard by that player alone. Sounds: Documentation/Audio.md.

const ACCEPT_SOUND: StringName = &"ui_quest_accept"
const COMPLETE_SOUND: StringName = &"ui_quest_complete"

## The quests to listen to.
@export var quest_log: QuestLogComponent


func _ready() -> void:
	if quest_log == null:
		push_warning("QuestSoundsComponent: no quest_log set, doing nothing.")
		return
	quest_log.added.connect(_on_quest_log_added)
	quest_log.completed.connect(_on_quest_log_completed)


func _on_quest_log_added(_quest: QuestData) -> void:
	Sounds.play_ui(ACCEPT_SOUND)


func _on_quest_log_completed(_quest: QuestData) -> void:
	Sounds.play_ui(COMPLETE_SOUND)
