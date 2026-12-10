extends GymMechanic
## I opens and closes the inventory screen (Esc closes it too). The Gym is
## paused while it's open, so the player stands still.
##
## The bag, equipment and stats are the player's Inventory, Equipment and
## Stats components. The name is a placeholder.

const InventoryScreenScene: PackedScene = preload("res://scenes/ui/inventory_screen.tscn")
## Above the Gym's own UI.
const SCREEN_LAYER: int = 10

## TODO: placeholder name until naming exists.
@export var character_name: String = "Adventurer"

var _screen: InventoryScreen


func _unhandled_input(event: InputEvent) -> void:
	if context == null or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_I:
		toggle()
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == KEY_ESCAPE and _screen.visible:
		close()
		get_viewport().set_input_as_handled()


func setup(new_context: GymContext) -> void:
	super(new_context)
	# Keeps reading I and Esc, and keeps the screen working, while the Gym is
	# paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.name = "InventoryLayer"
	layer.layer = SCREEN_LAYER
	add_child(layer)
	_screen = InventoryScreenScene.instantiate() as InventoryScreen
	_screen.visible = false
	layer.add_child(_screen)


func get_help() -> String:
	return "I: inventory (drag items, right-click to equip)"


## Opens the screen if it's closed, closes it if it's open.
func toggle() -> void:
	if _screen.visible:
		close()
	else:
		open()


func open() -> void:
	_screen.set_character_name(character_name)
	_screen.set_portrait(_get_portrait())
	_screen.show_for(context.inventory, context.equipment, context.stats)
	get_tree().paused = true


func close() -> void:
	_screen.hide()
	get_tree().paused = false


## Returns the player's current south-facing idle frame.
func _get_portrait() -> Texture2D:
	var frames := context.player.sprite.sprite_frames
	var animation := CharacterSheet.animation_name(CharacterSheet.IDLE, &"s")
	if frames == null or not frames.has_animation(animation):
		return null
	return frames.get_frame_texture(animation, 0)
