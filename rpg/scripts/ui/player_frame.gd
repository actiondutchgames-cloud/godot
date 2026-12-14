class_name PlayerFrame
extends PanelContainer
## The player's frame in the top-left corner of the HUD, World of Warcraft
## style: a small portrait of their head and shoulders, their name, and
## health and mana bars with the numbers on them.
##
## The portrait is the character's south idle frame with what they wear
## (CharacterSheet.get_portrait()); whoever shows the frame calls
## set_portrait() again when the look changes (EquipmentLook.look_changed),
## so new gear shows at once.
##
## Health follows a HealthComponent when the character has one; maxima come
## from StatsComponent (max_health, max_mana), so gear that changes them
## updates the bars. TODO: the player has no health of their own yet, and
## nothing spends mana (Combat.md, Skills.md): both bars show full.

## Placeholder look. TODO: UI art is TBD (ArtStyle.md).
const COLOR_NAME := UiStyle.COLOR_GOLD
const COLOR_PORTRAIT_BACKGROUND := Color("#1c1c30")
const COLOR_PORTRAIT_BORDER := UiStyle.COLOR_GOLD
const PORTRAIT_BORDER_WIDTH: float = 2.0

var _stats: StatsComponent = null
var _health: HealthComponent = null
var _portrait_texture: Texture2D = null

@onready var _portrait: Control = %Portrait
@onready var _name: Label = %Name
@onready var _health_bar: StatBar = %HealthBar
@onready var _mana_bar: StatBar = %ManaBar


func _ready() -> void:
	_portrait.draw.connect(_draw_portrait)
	_name.add_theme_color_override(&"font_color", COLOR_NAME)


## Shows the frame for a character's stats and, if it has one, its health
## (null: full health from the stats).
func show_for(stats: StatsComponent, health: HealthComponent = null) -> void:
	if _stats != null:
		_stats.changed.disconnect(_refresh)
	if _health != null:
		_health.changed.disconnect(_on_health_changed)
	_stats = stats
	_health = health
	if _stats != null:
		_stats.changed.connect(_refresh)
	if _health != null:
		_health.changed.connect(_on_health_changed)
	_refresh()
	show()


## Shows the character's name, already in the player's language.
func set_character_name(text: String) -> void:
	_name.text = text


## Shows a new picture of the character (a whole frame; the frame shows the
## head and shoulders). Null shows an empty portrait.
func set_portrait(texture: Texture2D) -> void:
	_portrait_texture = texture
	_portrait.queue_redraw()


func _refresh() -> void:
	if _stats == null:
		return
	if _health != null:
		_health_bar.set_values(_health.health, _health.max_health)
	else:
		_health_bar.set_values(_stats.max_health, _stats.max_health)
	_mana_bar.set_values(_stats.max_mana, _stats.max_mana)


## Draws the portrait's square, the head and shoulders scaled to fill it in
## whole pixels, and a gold border.
func _draw_portrait() -> void:
	var box := Rect2(Vector2.ZERO, _portrait.size)
	_portrait.draw_rect(box, COLOR_PORTRAIT_BACKGROUND)
	if _portrait_texture != null:
		var region := CharacterSheet.HEAD_REGION
		var inner := box.grow(-PORTRAIT_BORDER_WIDTH)
		var zoom := floorf(minf(inner.size.x / region.size.x, inner.size.y / region.size.y))
		var picture_size := region.size * maxf(zoom, 1.0)
		var picture := Rect2((inner.position + (inner.size - picture_size) * 0.5).floor(),
				picture_size)
		_portrait.draw_texture_rect_region(_portrait_texture, picture, region)
	_portrait.draw_rect(box.grow(-PORTRAIT_BORDER_WIDTH * 0.5), COLOR_PORTRAIT_BORDER, false,
			PORTRAIT_BORDER_WIDTH)


func _on_health_changed(_health_value: int, _max_health: int) -> void:
	_refresh()
