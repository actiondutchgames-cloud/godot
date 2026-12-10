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

## How far above the bottom of the interactable's area the prompt points, in
## map pixels.
@export var prompt_height: float = 28.0

var _interactor: InteractorComponent
## The interactable whose prompt is shown (and watched for changes), or null.
var _shown: InteractableComponent = null
var _layer: CanvasLayer
var _item_prompt: ItemTooltipGroup
var _text_prompt: ItemTooltip


func _process(_delta: float) -> void:
	if not is_instance_valid(_shown):
		return
	var area := _shown.get_global_area()
	var anchor := Vector2(area.get_center().x, area.end.y - prompt_height)
	var screen_point := get_viewport().get_canvas_transform() * anchor
	var bounds := get_viewport().get_visible_rect()
	if _item_prompt.visible:
		_item_prompt.place_above(screen_point, bounds)
	if _text_prompt.visible:
		var prompt_size := _text_prompt.get_combined_minimum_size()
		_text_prompt.position = (
				screen_point - Vector2(prompt_size.x * 0.5, prompt_size.y)
		).round()


func _notification(what: int) -> void:
	# Hide the prompt while the game is paused (for example behind the
	# inventory screen).
	if _layer == null:
		return
	if what == NOTIFICATION_PAUSED:
		_layer.hide()
	elif what == NOTIFICATION_UNPAUSED:
		_layer.show()


func _unhandled_input(event: InputEvent) -> void:
	if context == null or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_F:
		_interactor.interact()


func setup(new_context: GymContext) -> void:
	super(new_context)
	_interactor = context.interactor
	_layer = CanvasLayer.new()
	_layer.name = "PromptLayer"
	_layer.layer = PROMPT_LAYER
	add_child(_layer)
	_item_prompt = ItemTooltipGroup.new()
	_item_prompt.hide()
	_layer.add_child(_item_prompt)
	_text_prompt = ItemTooltip.new()
	_text_prompt.hide()
	_layer.add_child(_text_prompt)
	_interactor.focus_changed.connect(_on_interactor_focus_changed)
	context.equipment.changed.connect(_on_equipment_changed)


func get_help() -> String:
	return "F: interact (open and close doors and gates, pick up items)"


func _refresh() -> void:
	_item_prompt.hide()
	_text_prompt.hide()
	if not is_instance_valid(_shown):
		return
	var footer := "F  %s" % _shown.prompt
	var pickup := _shown.target as ItemPickup
	if pickup != null and pickup.item != null:
		_item_prompt.show_items(pickup.item, _get_replaced(pickup.item), footer)
	else:
		_text_prompt.show_text(footer)
		_text_prompt.show()
	_process(0.0)


## Returns what the player wears in the slot item would go in, or null.
func _get_replaced(item: ItemData) -> ItemData:
	var slot := context.equipment.find_slot_for(item)
	if slot < 0:
		return null
	return context.equipment.get_item(slot as EquipmentComponent.Slot)


func _on_interactor_focus_changed(new_focus: InteractableComponent) -> void:
	if is_instance_valid(_shown):
		_shown.prompt_changed.disconnect(_on_focus_prompt_changed)
	_shown = new_focus
	if _shown != null:
		_shown.prompt_changed.connect(_on_focus_prompt_changed)
	_refresh()


func _on_focus_prompt_changed(_new_prompt: String) -> void:
	_refresh()


func _on_equipment_changed(_slot: EquipmentComponent.Slot) -> void:
	_refresh()
