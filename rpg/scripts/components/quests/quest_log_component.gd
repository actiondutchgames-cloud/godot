class_name QuestLogComponent
extends Node
## Component: the quests a character has taken.
##
## On the player for now. An NPC offering a quest finds it on whoever talks
## to it (find_on()), adds the quest when it's accepted, and hands it in
## (turn_in()) when the character brings back the quest's item. Taken quests
## stay in the log once completed.
## TODO: progress, dropping quests, saving, and a quest screen are TBD.

## Emitted when a quest is taken.
signal added(quest: QuestData)
## Emitted when a quest is handed in.
signal completed(quest: QuestData)

## Quest id -> the quest, for every quest taken (completed ones included).
var _quests: Dictionary[StringName, QuestData] = {}
## Ids of the quests completed, as a set.
var _completed: Dictionary[StringName, bool] = {}


## Returns an entity's QuestLogComponent (a direct child), or null.
static func find_on(entity: Node) -> QuestLogComponent:
	return NodeUtils.find_child_of_type(entity, QuestLogComponent) as QuestLogComponent


## Takes a quest. Does nothing if it's already taken.
func add(quest: QuestData) -> void:
	if quest == null or has(quest):
		return
	_quests[quest.id] = quest
	added.emit(quest)


## Returns true if the quest has been taken (completed or not).
func has(quest: QuestData) -> bool:
	return quest != null and _quests.has(quest.id)


## Returns true if the quest has been handed in.
func is_completed(quest: QuestData) -> bool:
	return quest != null and _completed.has(quest.id)


## Returns true if the quest is taken, not completed, and inventory holds its
## required item.
func can_turn_in(quest: QuestData, inventory: InventoryComponent) -> bool:
	return (
			has(quest) and not is_completed(quest)
			and quest.required_item != null
			and inventory != null and inventory.find(quest.required_item) >= 0
	)


## Hands the quest in: takes its required item out of inventory, pays its
## reward_currency into it and marks it completed. Returns false (and does
## nothing) if it can't be handed in (can_turn_in()).
func turn_in(quest: QuestData, inventory: InventoryComponent) -> bool:
	if not can_turn_in(quest, inventory):
		return false
	inventory.remove(inventory.find(quest.required_item))
	inventory.currency += quest.reward_currency
	_completed[quest.id] = true
	completed.emit(quest)
	return true


## Returns every quest taken, in the order they were taken.
func get_quests() -> Array[QuestData]:
	var quests: Array[QuestData] = []
	quests.assign(_quests.values())
	return quests
