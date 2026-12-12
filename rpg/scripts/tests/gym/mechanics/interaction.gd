extends GymMechanic
## F uses the door, gate, item or other interactable next to the player, and a
## prompt floats over whatever F would use: "F  Open" for a door, or the
## item's full tooltip (compared with what the player wears) for an item on
## the ground.
##
## Finding what's in reach is the player's Interactor component
## (InteractorComponent); this mechanic only reads the key and shows the prompt.
## The prompt is drawn on its own CanvasLayer at screen size, so its text stays
## sharp under the camera's zoom.

## Above the map, below the inventory screen.
const PROMPT_LAYER: int = 5
## "F  Open": {key} and {action}.
const PROMPT_FORMAT_KEY: StringName = &"ui.prompt.key_action"

## How far above the bottom of the interactable's area the prompt points, in
## map pixels. Each interactable can lift it further (prompt_lift).
@export var prompt_height: float = 28.0

var _interactor: InteractorComponent
## The interactable whose prompt is shown (and watched for changes), or null.
var _shown: InteractableComponent = null
var _layer: CanvasLayer
var _item_prompt: ItemTooltipGroup
var _text_prompt: ItemTooltip


func _process(_delta: float) -> void:
	_place_prompt()


func _notification(what: int) -> void:
	# Hide the prompt while the game is paused (for example behind the
	# inventory screen).
	if _layer == null:
		return
	if what == NOTIFICATION_PAUSED:
		_layer.hide()
	elif what == NOTIFICATION_UNPAUSED:
		_layer.show()
	elif what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _get_pressed_key(event) == KEY_F:
		_interactor.interact()


func setup(new_context: GymContext) -> void:
	super(new_context)
	_interactor = context.interactor
	_layer = CanvasLayer.new()
	_layer.name = "PromptLayer"
	_layer.layer = PROMPT_LAYER
	add_child(_layer)
	_item_prompt = ItemTooltipGroup.new()
	_item_prompt.stats = context.stats
	_item_prompt.hide()
	_layer.add_child(_item_prompt)
	_text_prompt = ItemTooltip.new()
	_text_prompt.hide()
	_layer.add_child(_text_prompt)
	_interactor.focus_changed.connect(_on_interactor_focus_changed)
	context.equipment.changed.connect(_on_equipment_changed)
	context.stats.unlocked.connect(_on_stats_unlocked)
	set_process(false)


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.interaction")


## Keeps the shown prompt over its interactable as the camera moves.
func _place_prompt() -> void:
	if not is_instance_valid(_shown) or _shown.prompt.is_empty():
		return
	var area := _shown.get_global_area()
	var anchor := Vector2(area.get_center().x, area.end.y - prompt_height - _shown.prompt_lift)
	var screen_point := get_viewport().get_canvas_transform() * anchor
	var bounds := get_viewport().get_visible_rect()
	if _item_prompt.visible:
		_item_prompt.place_above(screen_point, bounds)
	if _text_prompt.visible:
		var prompt_size := _text_prompt.get_combined_minimum_size()
		_text_prompt.position = (
				screen_point - Vector2(prompt_size.x * 0.5, prompt_size.y)
		).round()


func _refresh() -> void:
	_item_prompt.hide()
	_text_prompt.hide()
	# Only follow the camera while a prompt is shown.
	# An empty prompt shows nothing (an NPC mid-conversation shows its own hint).
	var has_prompt: bool = is_instance_valid(_shown) and not _shown.prompt.is_empty()
	set_process(has_prompt)
	if not has_prompt:
		return
	var footer := LocalizationDB.localize_format(PROMPT_FORMAT_KEY, {
		"key": InteractorComponent.KEY_NAME,
		"action": LocalizationDB.localize(_shown.prompt),
	})
	var pickup := _shown.target as ItemPickup
	if pickup != null and pickup.item != null:
		var replaced := context.equipment.get_replaced_by(pickup.item)
		_item_prompt.show_items(pickup.item, replaced, footer)
	else:
		_text_prompt.show_text(footer)
		_text_prompt.show()
	_place_prompt()


func _on_interactor_focus_changed(new_focus: InteractableComponent) -> void:
	if is_instance_valid(_shown):
		_shown.prompt_changed.disconnect(_on_focus_prompt_changed)
	_shown = new_focus
	if _shown != null:
		_shown.prompt_changed.connect(_on_focus_prompt_changed)
	_refresh()


func _on_focus_prompt_changed(_new_prompt: StringName) -> void:
	_refresh()


func _on_equipment_changed(_slot: EquipmentComponent.Slot) -> void:
	_refresh()


func _on_stats_unlocked(_stat: Stats.Stat) -> void:
	_refresh()
