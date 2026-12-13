class_name Npc
extends GridCharacter
## A character the player can walk up to and talk to with F.
##
## One script for every NPC: who it is (look, name, lines) is data, an
## NpcData. The root wires its components together: Interactable
## (InteractableComponent) lets a character use it, Dialogue
## (DialogueComponent) steps through data.lines, and SpeechBubble
## (SpeechBubbleComponent) shows each page over its head. Umbrella
## (HeldUmbrella) comes out in the rain once the level calls set_weather().
##
## F starts the conversation; while it's going on, F moves to the next page,
## and F on the last page ends it and closes the bubble. Walking away
## (further than leave_distance) ends it too.
##
## An NPC with a quest (data.quest) ends its lines with the offer: Accept and
## Deny buttons in the bubble, clicked with the mouse. Accepting adds the
## quest to the listener's QuestLogComponent; then it says data.accept_lines
## (or data.deny_lines). Once taken, it says data.quest_taken_lines instead.
## Talking to it with the quest's item in the bag hands the quest in
## (QuestLogComponent.turn_in(): item taken, reward paid) and it says
## data.turn_in_lines; after that, data.quest_done_lines.
## Someone without a quest log just hears the lines. During a conversation the
## interactable's prompt is empty, so "F  Talk" doesn't cover the bubble: the
## bubble shows its own hint ("F  Next page...", "F  End").
##
## In multiplayer each player has their own conversation, on their own screen
## (the interactable isn't shared), but the host decides which way the NPC
## faces and when its umbrella comes out: talked_to lets a game ask the host,
## turned lets the host tell everyone, and on the other games is_remote stops
## the NPC turning by itself.
##
## It stands still for now. Its interact area is its footprint (plus
## talk_area_margin), worked out when it's placed (place_at()).
## TODO: a movement component (Architecture.md → "Planned components") would
## move it; the area would then need to follow it.

## Emitted when someone starts a conversation with it here.
signal talked_to(listener: GridCharacter)
## Emitted when it turns to face a new way.
signal turned(new_facing: StringName)

## The quest offer's answers: indexes into QUEST_CHOICES.
enum QuestChoice {
	ACCEPT,
	DENY,
}

## Prompt shown next to the interact key (localization key).
const TALK_PROMPT: StringName = &"ui.prompt.talk"
## The quest offer's buttons (localization keys), in QuestChoice order.
const QUEST_CHOICES: Array[StringName] = [&"ui.dialogue.accept", &"ui.dialogue.deny"]

@export var data: NpcData
## The parts and colours data.appearance picks from.
@export var options: CharacterOptions
@export var interactable: InteractableComponent
@export var dialogue: DialogueComponent
@export var speech_bubble: SpeechBubbleComponent
## Optional: the umbrella it pulls out in the rain, in data.umbrella_color.
## The level hands it the weather with set_weather().
@export var umbrella: HeldUmbrella
## How far the interact area reaches out past the NPC's footprint, in pixels.
## With the Interactor's reach (20 px), 8 lets a player standing in the middle
## of a neighbouring cell talk to it, but not from a diagonal cell.
@export var talk_area_margin: float = 8.0
## How far from the interact area the listener's feet may get before the
## conversation ends, in pixels.
@export var leave_distance: float = 40.0
## How much its idle animation's speed may differ from normal, as a share:
## 0.15 picks between 85% and 115%. With a random start frame, so NPCs
## standing together don't breathe in step.
@export_range(0.0, 0.5, 0.01) var idle_speed_variation: float = 0.15

## True while another game (the multiplayer host) decides which way it
## faces: it doesn't turn toward whoever talks to it here.
var is_remote: bool = false

## The character being talked to, or null when there is no conversation.
var _listener: GridCharacter = null


func _ready() -> void:
	super()
	if data == null or options == null or data.appearance == null:
		push_warning("Npc %s: no data, options or appearance set, removing it." % name)
		queue_free()
		return
	CharacterSpriteBaker.apply_to(sprite, data.appearance, options, facing)
	_randomize_idle()
	_set_up_umbrella()
	interactable.target = self
	interactable.prompt = TALK_PROMPT
	# Each player talks to it on their own screen.
	interactable.is_shared = false
	_update_interactable()
	interactable.interacted.connect(_on_interactable_interacted)
	speech_bubble.voice_pitch = data.voice_pitch
	dialogue.page_shown.connect(speech_bubble.show_page)
	dialogue.choices_offered.connect(speech_bubble.show_choices)
	speech_bubble.choice_pressed.connect(dialogue.choose)
	dialogue.chosen.connect(_on_dialogue_chosen)
	dialogue.finished.connect(_on_dialogue_finished)


func _process(delta: float) -> void:
	super(delta)
	if _listener == null:
		return
	if not is_instance_valid(_listener):
		dialogue.stop()
		return
	var distance := ShapeUtils.distance_to_rect(
			_listener.get_global_feet_position(), interactable.get_global_area())
	if distance > leave_distance:
		dialogue.stop()


## Puts the NPC's feet at the centre of a cell (GridCharacter.place_at()) and
## moves its interact area there.
func place_at(new_cell: Vector2i) -> void:
	super(new_cell)
	_update_interactable()


## Turns the NPC toward a point in its parent's space, e.g. whoever talks to
## it. The idle animation picks up the new facing on the next frame.
func face_toward(point: Vector2) -> void:
	turn_to(CharacterSheet.nearest_direction(point - get_feet_position()))


## Turns the NPC to face a direction (one of CharacterSheet.DIRECTIONS; others
## are ignored).
func turn_to(direction: StringName) -> void:
	if direction == facing or not direction in CharacterSheet.DIRECTIONS:
		return
	facing = direction
	turned.emit(facing)


## Lets the NPC's umbrella follow a weather: out in the rain, away when it
## clears. Does nothing for an NPC without one.
func set_weather(weather: WeatherCycle) -> void:
	if umbrella != null:
		umbrella.weather = weather


## Picks this NPC's idle speed and starts its idle animation at a random
## point.
func _randomize_idle() -> void:
	idle_speed_scale = randf_range(1.0 - idle_speed_variation, 1.0 + idle_speed_variation)
	sprite.speed_scale = idle_speed_scale
	var frame_count := sprite.sprite_frames.get_frame_count(sprite.animation)
	sprite.set_frame_and_progress(randi() % frame_count, randf())


## Colours the umbrella with data.umbrella_color, or a random cloth colour.
func _set_up_umbrella() -> void:
	if umbrella == null or options.cloth_colors.is_empty():
		return
	var color := CharacterOptions.find_palette(options.cloth_colors, data.umbrella_color)
	if color == null:
		if not data.umbrella_color.is_empty():
			push_warning("Npc %s: no cloth colour %s for the umbrella, picking one."
					% [name, data.umbrella_color])
		color = options.cloth_colors.pick_random()
	umbrella.palette = color


## Makes the interact area the NPC's footprint plus talk_area_margin, on the
## level it stands on.
func _update_interactable() -> void:
	interactable.area = get_footprint().grow(talk_area_margin)
	interactable.level = level


## Returns true if this NPC has a quest that the character can still take.
func _can_offer_quest(quests: QuestLogComponent) -> bool:
	return data.quest != null and quests != null and not quests.has(data.quest)


## Returns what to say to someone who has taken the quest, handing it in
## first if they brought its item. Falls back to data.lines where the quest's
## lines are empty.
func _get_quest_lines(
		quests: QuestLogComponent,
		inventory: InventoryComponent,
) -> Array[StringName]:
	var lines := data.quest_taken_lines
	if quests.is_completed(data.quest):
		lines = data.quest_done_lines
	elif quests.turn_in(data.quest, inventory):
		lines = data.turn_in_lines
	return data.lines if lines.is_empty() else lines


func _on_interactable_interacted(actor: GridCharacter) -> void:
	if dialogue.is_active():
		dialogue.advance()
		return
	var quests := QuestLogComponent.find_on(actor)
	var lines: Array[StringName] = data.lines
	var choices: Array[StringName] = []
	if _can_offer_quest(quests):
		choices = QUEST_CHOICES
	elif data.quest != null and quests != null:
		lines = _get_quest_lines(quests, InventoryComponent.find_on(actor))
	if lines.is_empty():
		return
	_listener = actor
	if not is_remote:
		face_toward(actor.get_feet_position())
	talked_to.emit(actor)
	interactable.prompt = &""
	dialogue.start(lines, choices)


func _on_dialogue_chosen(index: int) -> void:
	var lines := data.deny_lines
	if index == QuestChoice.ACCEPT:
		var quests := QuestLogComponent.find_on(_listener)
		if quests != null:
			quests.add(data.quest)
		lines = data.accept_lines
	if lines.is_empty():
		dialogue.stop()
	else:
		dialogue.start(lines)


func _on_dialogue_finished() -> void:
	_listener = null
	speech_bubble.close()
	interactable.prompt = TALK_PROMPT
